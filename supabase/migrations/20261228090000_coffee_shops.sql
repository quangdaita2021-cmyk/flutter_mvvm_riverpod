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
  position integer not null default 0,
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
  unique (id, shop_id)
);
create index on public.orders (shop_id, closed_at);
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
  unit_price integer not null check (unit_price >= 0),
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

create function private.is_open(p_order_id uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.orders where id = p_order_id and status = 'open'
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

-- Holds the order open while the line is added, so that it cannot be paid in
-- between without the new line.
create function private.guard_new_line() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  perform 1 from public.orders
    where id = new.order_id and status = 'open' for share;
  if not found then
    raise exception 'The order is closed';
  end if;
  return new;
end;
$$;

create trigger guard_new_line before insert on public.order_lines
  for each row execute function private.guard_new_line();

-- Orders are opened, paid and cancelled only through these functions.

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

  select sum(unit_price::bigint * quantity) into v_total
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
revoke all on function public.open_order, public.pay_order, public.cancel_order
  from public, anon;

grant usage on schema private to authenticated;
grant execute on function private.is_member, private.is_owner,
  private.is_being_made, private.is_open to authenticated;
grant execute on function public.open_order, public.pay_order,
  public.cancel_order to authenticated;
grant select on public.shops, public.shop_members, public.orders
  to authenticated;
grant select, insert, update, delete on public.products, public.cafe_tables
  to authenticated;
grant select, insert, delete on public.order_lines to authenticated;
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

-- Staff see the orders they work on, not past sales. A closed order stays
-- visible for a moment, so that other devices learn that it was closed.
create policy "owners see all orders, staff the current ones" on public.orders
  for select to authenticated using (
    private.is_owner(shop_id)
    or (
      private.is_member(shop_id)
      and (
        status = 'open'
        or closed_at > now() - interval '15 minutes'
        or private.is_being_made(id)
      )
    )
  );

create policy "lines are seen with their order" on public.order_lines
  for select to authenticated using (
    exists (select 1 from public.orders where orders.id = order_id)
  );
create policy "members add drafts to open orders" on public.order_lines
  for insert to authenticated with check (
    private.is_member(shop_id) and status = 'draft' and private.is_open(order_id)
  );
-- Also after payment: a takeaway paid first still has to be made.
create policy "members move lines forward" on public.order_lines
  for update to authenticated
  using (private.is_member(shop_id)) with check (private.is_member(shop_id));
create policy "members remove drafts" on public.order_lines
  for delete to authenticated using (
    private.is_member(shop_id) and status = 'draft' and private.is_open(order_id)
  );

-- Other devices of the shop hear about changes right away.
alter publication supabase_realtime add table
  public.products, public.cafe_tables, public.orders, public.order_lines;
