-- Data of all coffee shops. Every row belongs to one shop, and row level
-- security keeps each shop's people inside their own shop.

create schema if not exists private;

create type public.shop_role as enum ('owner', 'staff');
create type public.order_status as enum ('open', 'paid', 'cancelled');
create type public.line_status as enum ('draft', 'preparing', 'done');
create type public.payment_method as enum ('cash', 'transfer');

create table public.shops (
  id uuid primary key default gen_random_uuid(),
  name text not null check (length(trim(name)) between 1 and 80),
  created_at timestamptz not null default now()
);

create table public.shop_members (
  shop_id uuid not null references public.shops on delete cascade,
  user_id uuid not null references auth.users on delete cascade,
  role public.shop_role not null default 'staff',
  primary key (shop_id, user_id)
);
create index on public.shop_members (user_id);

create table public.products (
  shop_id uuid not null references public.shops on delete cascade,
  id text not null,
  name text not null check (length(trim(name)) > 0),
  category text not null check (category in ('coffee', 'tea', 'blended', 'cake')),
  price integer not null check (price >= 0),
  image text check (length(image) < 1000000),
  is_available boolean not null default true,
  position integer not null default 1000,
  created_at timestamptz not null default now(),
  primary key (shop_id, id)
);

create table public.cafe_tables (
  shop_id uuid not null references public.shops on delete cascade,
  number integer not null check (number > 0),
  name text,
  primary key (shop_id, number)
);

create table public.orders (
  id uuid primary key default gen_random_uuid(),
  shop_id uuid not null references public.shops on delete cascade,
  -- Restarts from 1 every day in every shop.
  number integer not null,
  -- Null for takeaway. The name is kept as it was when the order was opened.
  table_number integer,
  table_name text,
  status public.order_status not null default 'open',
  payment_method public.payment_method,
  cash_received integer check (cash_received >= 0),
  created_at timestamptz not null default now(),
  closed_at timestamptz,
  -- Also moves when a line changes, so watching the orders is enough.
  updated_at timestamptz not null default now(),
  unique (id, shop_id)
);
create index on public.orders (shop_id, closed_at);
create index on public.orders (shop_id, updated_at);
-- Two waiters opening the same table at once must end up in one order.
create unique index one_open_order_per_table
  on public.orders (shop_id, table_number)
  where status = 'open' and table_number is not null;

create table public.order_lines (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null,
  shop_id uuid not null,
  -- Name and price are copies, so later menu changes leave the order alone.
  product_id text not null,
  product_name text not null,
  product_category text not null,
  product_price integer not null check (product_price >= 0),
  -- Size and toppings.
  extra_price integer not null default 0 check (extra_price >= 0),
  options jsonb,
  note text not null default '',
  quantity integer not null default 1 check (quantity between 1 and 999),
  status public.line_status not null default 'draft',
  created_at timestamptz not null default now(),
  sent_at timestamptz,
  foreign key (order_id, shop_id)
    references public.orders (id, shop_id) on delete cascade
);
create index on public.order_lines (order_id);
create index on public.order_lines (shop_id) where status = 'preparing';

create table private.order_counters (
  shop_id uuid not null references public.shops on delete cascade,
  day date not null,
  last_number integer not null,
  primary key (shop_id, day)
);

-- Helpers. They run as their owner, so policies can use them without
-- checking each other in circles.

create function private.is_member(p_shop_id uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.shop_members
    where shop_id = p_shop_id and user_id = auth.uid()
  );
$$;

create function private.is_owner(p_shop_id uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.shop_members
    where shop_id = p_shop_id and user_id = auth.uid() and role = 'owner'
  );
$$;

create function private.is_being_made(p_order_id uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.order_lines
    where order_id = p_order_id and status = 'preparing'
  );
$$;

-- A line can be changed until it is sent; after that it only moves forward.
create function private.guard_order_line() returns trigger
language plpgsql set search_path = '' as $$
begin
  if new.status < old.status then
    raise exception 'A line cannot go back from % to %', old.status, new.status;
  end if;
  if old.status <> 'draft'
    and (new.quantity, new.note) is distinct from (old.quantity, old.note) then
    raise exception 'A line already sent to the bar cannot be changed';
  end if;
  if old.status = 'draft' and new.status <> 'draft' then
    new.sent_at := now();
  end if;
  return new;
end;
$$;

create trigger guard_order_line before update on public.order_lines
  for each row execute function private.guard_order_line();

create function private.touch_order() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  update public.orders set updated_at = clock_timestamp()
    where id = coalesce(new.order_id, old.order_id);
  return null;
end;
$$;

create trigger touch_order after insert or update or delete on public.order_lines
  for each row execute function private.touch_order();

-- Orders are opened, filled, paid and cancelled only through these functions.

-- Returns the order already open at the table, or a new one.
create function public.open_order(
  p_shop_id uuid,
  p_table_number integer default null
) returns public.orders
language plpgsql security definer set search_path = '' as $$
declare
  v_order public.orders;
  v_table public.cafe_tables;
  v_number integer;
begin
  if not private.is_member(p_shop_id) then
    raise exception 'Not a member of this shop' using errcode = '42501';
  end if;

  if p_table_number is not null then
    -- Locks the table, so a second waiter waits here and then finds the order.
    select * into v_table from public.cafe_tables
      where shop_id = p_shop_id and number = p_table_number for update;
    if not found then
      raise exception 'Table % does not exist', p_table_number;
    end if;
    select * into v_order from public.orders
      where shop_id = p_shop_id and table_number = p_table_number
        and status = 'open';
    if found then
      return v_order;
    end if;
  end if;

  insert into private.order_counters as counter (shop_id, day, last_number)
    values (p_shop_id, (now() at time zone 'Asia/Ho_Chi_Minh')::date, 1)
    on conflict (shop_id, day)
      do update set last_number = counter.last_number + 1
    returning last_number into v_number;

  insert into public.orders (shop_id, number, table_number, table_name)
    values (p_shop_id, v_number, p_table_number, v_table.name)
    returning * into v_order;
  return v_order;
end;
$$;

-- Adds a product to the order, or to the one open at the table, or to a new one.
-- The price comes from the menu. Returns the order's id.
create function public.add_line(
  p_shop_id uuid,
  p_order_id uuid,
  p_table_number integer,
  p_product_id text,
  p_quantity integer,
  p_extra_price integer default 0,
  p_options jsonb default null,
  p_note text default ''
) returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  v_order_id uuid;
  v_product public.products;
begin
  if not private.is_member(p_shop_id) then
    raise exception 'Not a member of this shop' using errcode = '42501';
  end if;
  select * into v_product from public.products
    where shop_id = p_shop_id and id = p_product_id and is_available;
  if not found then
    raise exception 'The product is not on sale';
  end if;

  -- The lock keeps the order from being paid before the line is in it.
  select id into v_order_id from public.orders
    where id = p_order_id and shop_id = p_shop_id and status = 'open'
    for no key update;
  if not found then
    v_order_id := (public.open_order(p_shop_id, p_table_number)).id;
    perform 1 from public.orders
      where id = v_order_id and status = 'open' for no key update;
    if not found then
      raise exception 'The order was just closed';
    end if;
  end if;

  update public.order_lines set quantity = quantity + p_quantity
    where id = (
      select id from public.order_lines
      where order_id = v_order_id
        and status = 'draft'
        and product_id = p_product_id
        and product_name = v_product.name
        and product_price = v_product.price
        and extra_price = p_extra_price
        and options is not distinct from p_options
        and note = p_note
      limit 1
    );
  if not found then
    insert into public.order_lines (
      order_id, shop_id, product_id, product_name, product_category,
      product_price, extra_price, options, note, quantity
    ) values (
      v_order_id, p_shop_id, p_product_id, v_product.name, v_product.category,
      v_product.price, p_extra_price, p_options, p_note, p_quantity
    );
  end if;
  return v_order_id;
end;
$$;

-- Removes a line that was not sent. An order left empty is cancelled.
create function public.remove_line(p_line_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_order_id uuid;
begin
  delete from public.order_lines
    where id = p_line_id and status = 'draft' and private.is_member(shop_id)
    returning order_id into v_order_id;
  if not found then
    raise exception 'The line cannot be removed';
  end if;
  if not exists (
    select 1 from public.order_lines where order_id = v_order_id
  ) then
    update public.orders set status = 'cancelled', closed_at = now()
      where id = v_order_id and status = 'open';
  end if;
end;
$$;

-- Closes the order. Anything not sent yet goes to the bar.
create function public.pay_order(
  p_order_id uuid,
  p_method public.payment_method,
  p_cash_received integer default null
) returns public.orders
language plpgsql security definer set search_path = '' as $$
declare
  v_order public.orders;
  v_total bigint;
begin
  select * into v_order from public.orders where id = p_order_id for update;
  if not found or not private.is_member(v_order.shop_id) then
    raise exception 'Order not found' using errcode = '42501';
  end if;
  if v_order.status <> 'open' then
    raise exception 'The order is already closed';
  end if;

  select sum((product_price + extra_price)::bigint * quantity) into v_total
    from public.order_lines where order_id = p_order_id;
  if v_total is null then
    raise exception 'The order is empty';
  end if;
  if p_method = 'cash' and coalesce(p_cash_received, v_total) < v_total then
    raise exception 'Not enough cash';
  end if;

  update public.order_lines set status = 'preparing'
    where order_id = p_order_id and status = 'draft';
  update public.orders
    set status = 'paid',
        payment_method = p_method,
        cash_received = case when p_method = 'cash' then p_cash_received end,
        closed_at = now()
    where id = p_order_id
    returning * into v_order;
  return v_order;
end;
$$;

-- Staff can only drop an order that the bar has not received yet.
create function public.cancel_order(p_order_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_order public.orders;
begin
  select * into v_order from public.orders where id = p_order_id for update;
  if not found or not private.is_member(v_order.shop_id) then
    raise exception 'Order not found' using errcode = '42501';
  end if;
  if v_order.status <> 'open' then
    raise exception 'The order is already closed';
  end if;
  if not private.is_owner(v_order.shop_id) and exists (
    select 1 from public.order_lines
    where order_id = p_order_id and status <> 'draft'
  ) then
    raise exception 'Only the owner can cancel an order sent to the bar'
      using errcode = '42501';
  end if;

  delete from public.order_lines
    where order_id = p_order_id and status <> 'done';
  update public.orders set status = 'cancelled', closed_at = now()
    where id = p_order_id;
end;
$$;

-- Sales of the caller's own shops, or of one of them, paid from p_from until
-- just before p_to.
create function public.revenue_report(
  p_from timestamptz,
  p_to timestamptz,
  p_shop_id uuid default null
) returns jsonb
language sql stable security definer set search_path = '' as $$
  with own_shops as (
    select shops.id, shops.name from public.shops
      join public.shop_members on shop_members.shop_id = shops.id
    where shop_members.user_id = auth.uid() and shop_members.role = 'owner'
      and (p_shop_id is null or shops.id = p_shop_id)
  ), sold as (
    select orders.id as order_id, orders.shop_id, orders.payment_method,
      lines.product_id, lines.product_name, lines.quantity,
      (lines.product_price + lines.extra_price)::bigint * lines.quantity as amount
    from public.orders
      join own_shops on own_shops.id = orders.shop_id
      join public.order_lines as lines on lines.order_id = orders.id
    where orders.status = 'paid'
      and orders.closed_at >= p_from and orders.closed_at < p_to
  )
  select jsonb_build_object(
    'order_count', (select count(distinct order_id) from sold),
    'revenue', (select coalesce(sum(amount), 0) from sold),
    'cash_revenue', (
      select coalesce(sum(amount), 0) from sold where payment_method = 'cash'
    ),
    'top_products', (
      select coalesce(jsonb_agg(product order by quantity desc), '[]') from (
        select max(product_name) as name, sum(quantity) as quantity,
          sum(amount) as revenue
        from sold group by product_id order by quantity desc limit 10
      ) as product
    ),
    'shops', (
      select coalesce(jsonb_agg(shop order by revenue desc, name), '[]') from (
        select own_shops.name, count(distinct sold.order_id) as order_count,
          coalesce(sum(sold.amount), 0) as revenue
        from own_shops left join sold on sold.shop_id = own_shops.id
        group by own_shops.id, own_shops.name
      ) as shop
    )
  );
$$;

-- For whoever runs the project, from the SQL editor: new shops and people. The
-- people need an account (Authentication > Users) first.

create function private.add_member(
  p_shop_id uuid,
  p_email text,
  p_role public.shop_role
) returns void
language plpgsql set search_path = '' as $$
declare
  v_user_id uuid;
begin
  select id into v_user_id from auth.users where email = lower(p_email);
  if not found then
    raise exception 'No account with the email %', p_email;
  end if;
  insert into public.shop_members (shop_id, user_id, role)
    values (p_shop_id, v_user_id, p_role)
    on conflict (shop_id, user_id) do update set role = excluded.role;
end;
$$;

create function private.create_shop(
  p_name text,
  p_owner_email text,
  p_table_count integer default 12
) returns uuid
language plpgsql set search_path = '' as $$
declare
  v_shop_id uuid;
begin
  insert into public.shops (name) values (p_name) returning id into v_shop_id;
  perform private.add_member(v_shop_id, p_owner_email, 'owner');
  insert into public.cafe_tables (shop_id, number)
    select v_shop_id, generate_series(1, p_table_count);
  return v_shop_id;
end;
$$;

-- A table with an open order cannot be removed: nobody could reach the order.
create function private.guard_table_removal() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if exists (
    select 1 from public.orders
    where shop_id = old.shop_id and table_number = old.number
      and status = 'open'
  ) then
    raise exception 'The table has an open order';
  end if;
  return old;
end;
$$;

create trigger guard_table_removal before delete on public.cafe_tables
  for each row execute function private.guard_table_removal();

-- Who can do what.

alter table public.shops enable row level security;
alter table public.shop_members enable row level security;
alter table public.products enable row level security;
alter table public.cafe_tables enable row level security;
alter table public.orders enable row level security;
alter table public.order_lines enable row level security;
alter table private.order_counters enable row level security;

revoke all on public.shops, public.shop_members, public.products,
  public.cafe_tables, public.orders, public.order_lines
  from anon, authenticated;
revoke all on all functions in schema private from public;
revoke all on function public.open_order, public.add_line, public.remove_line,
  public.pay_order, public.cancel_order, public.revenue_report
  from public, anon, authenticated;

grant usage on schema private to authenticated;
grant execute on function private.is_member, private.is_owner,
  private.is_being_made to authenticated;
grant execute on function public.add_line, public.remove_line,
  public.pay_order, public.cancel_order, public.revenue_report
  to authenticated;
grant select on public.shops, public.shop_members, public.orders,
  public.order_lines to authenticated;
grant select, insert, update, delete on public.products, public.cafe_tables
  to authenticated;
grant update (quantity, note, status) on public.order_lines to authenticated;

create policy "members see their shops" on public.shops
  for select to authenticated using (private.is_member(id));

create policy "people see themselves, owners their staff" on public.shop_members
  for select to authenticated
  using (user_id = (select auth.uid()) or private.is_owner(shop_id));

create policy "members see the menu" on public.products
  for select to authenticated using (private.is_member(shop_id));
create policy "owners add products" on public.products
  for insert to authenticated with check (private.is_owner(shop_id));
create policy "owners change products" on public.products
  for update to authenticated
  using (private.is_owner(shop_id)) with check (private.is_owner(shop_id));
create policy "owners remove products" on public.products
  for delete to authenticated using (private.is_owner(shop_id));

create policy "members see the tables" on public.cafe_tables
  for select to authenticated using (private.is_member(shop_id));
create policy "owners add tables" on public.cafe_tables
  for insert to authenticated with check (private.is_owner(shop_id));
create policy "owners change tables" on public.cafe_tables
  for update to authenticated
  using (private.is_owner(shop_id)) with check (private.is_owner(shop_id));
create policy "owners remove tables" on public.cafe_tables
  for delete to authenticated using (private.is_owner(shop_id));

-- Staff see the orders they work on, not past sales. A finished order stays
-- visible for a moment, so that other devices learn that it was finished.
create policy "owners see all orders, staff the current ones" on public.orders
  for select to authenticated using (
    private.is_owner(shop_id)
    or (
      private.is_member(shop_id)
      and (
        status = 'open'
        or updated_at > now() - interval '15 minutes'
        or private.is_being_made(id)
      )
    )
  );

create policy "lines are seen with their order" on public.order_lines
  for select to authenticated using (
    exists (select 1 from public.orders where orders.id = order_id)
  );
-- Also after payment: a takeaway paid first still has to be made.
create policy "members move lines forward" on public.order_lines
  for update to authenticated
  using (private.is_member(shop_id)) with check (private.is_member(shop_id));
-- Other devices of the shop hear about changes right away.
alter publication supabase_realtime add table
  public.products, public.cafe_tables, public.orders;
