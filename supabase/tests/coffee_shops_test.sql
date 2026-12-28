-- Two shops: A has an owner and a waiter, B has an owner.
\set ON_ERROR_STOP on
insert into auth.users values
  ('00000000-0000-0000-0000-00000000000a'), -- owner of A
  ('00000000-0000-0000-0000-0000000000a1'), -- staff of A
  ('00000000-0000-0000-0000-00000000000b'); -- owner of B
insert into public.shops (id, name) values
  ('10000000-0000-0000-0000-000000000000', 'A'),
  ('20000000-0000-0000-0000-000000000000', 'B');
insert into public.shop_members values
  ('10000000-0000-0000-0000-000000000000', '00000000-0000-0000-0000-00000000000a', 'owner'),
  ('10000000-0000-0000-0000-000000000000', '00000000-0000-0000-0000-0000000000a1', 'staff'),
  ('20000000-0000-0000-0000-000000000000', '00000000-0000-0000-0000-00000000000b', 'owner');

create function pg_temp.act_as(p text) returns void language sql as $$
  select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-0000000000' || p, false);
$$;
create function pg_temp.ok(p_name text, p_is_ok boolean) returns void
language plpgsql as $$
begin
  if p_is_ok is not true then raise exception 'FAILED: %', p_name; end if;
  raise notice 'ok: %', p_name;
end $$;
-- Passes when the statement is refused or touches no row.
create function pg_temp.refused(p_name text, p_sql text) returns void
language plpgsql as $$
declare v_count integer := 0;
begin
  begin
    execute p_sql;
    get diagnostics v_count = row_count;
  exception when others then
    raise notice 'ok: % (%)', p_name, sqlerrm;
    return;
  end;
  if v_count > 0 then raise exception 'FAILED: % was allowed', p_name; end if;
  raise notice 'ok: % (no rows)', p_name;
end $$;

set role authenticated;
\set A '''10000000-0000-0000-0000-000000000000'''

select pg_temp.act_as('0a');
insert into products (shop_id, id, name, category, price) values (:A, 'den', 'Cà phê đen', 'coffee', 25000);
insert into cafe_tables (shop_id, number, name) values (:A, 1, null), (:A, 2, 'Sân');

select pg_temp.act_as('a1');
select pg_temp.ok('staff see the menu', (select count(*) = 1 from products));
select pg_temp.refused('staff change a price', 'update products set price = 1');
select pg_temp.refused('staff remove a table', 'delete from cafe_tables');
select pg_temp.refused('staff make themselves owner', 'update shop_members set role = ''owner''');

select id as order_id, number from open_order(:A, 2) \gset
select pg_temp.ok('first order of the day is 1', :number = 1);
select pg_temp.ok('the same table gives the same order', (select id from open_order(:A, 2)) = :'order_id');
select pg_temp.ok('takeaway gets the next number', (select number from open_order(:A)) = 2);
select pg_temp.ok('the table name is kept', (select table_name from orders where id = :'order_id') = 'Sân');
insert into order_lines (order_id, shop_id, product_id, product_name, unit_price, quantity)
  values (:'order_id', :A, 'den', 'Cà phê đen', 25000, 2);
select pg_temp.refused('a line that skips the bar', format('insert into order_lines (order_id, shop_id, product_id, product_name, unit_price, status) values (%L, %L, ''x'', ''x'', 1, ''done'')', :'order_id', :A));
select pg_temp.refused('staff change the price of a line', 'update order_lines set unit_price = 1');
select pg_temp.refused('staff mark an order paid by hand', 'update orders set status = ''paid''');
update order_lines set status = 'preparing';
select pg_temp.ok('sending stamps the time', (select sent_at is not null from order_lines));
select pg_temp.refused('a sent line changes', 'update order_lines set quantity = 1');
select pg_temp.refused('a sent line is removed', 'delete from order_lines');
select pg_temp.refused('staff cancel a sent order', format('select cancel_order(%L)', :'order_id'));

select pg_temp.act_as('0b');
select pg_temp.ok('shop B sees nothing of A',
  (select count(*) from orders) + (select count(*) from order_lines) + (select count(*) from products)
  + (select count(*) from cafe_tables) = 0 and (select count(*) = 1 from shops) and (select count(*) = 1 from shop_members));
select pg_temp.refused('B opens an order in A', format('select open_order(%L)', :A));
select pg_temp.refused('B pays an order of A', format('select pay_order(%L, ''transfer'')', :'order_id'));
select pg_temp.refused('B cancels an order of A', format('select cancel_order(%L)', :'order_id'));
select pg_temp.refused('B adds to the menu of A', format('insert into products (shop_id, id, name, category, price) values (%L, ''x'', ''x'', ''tea'', 1)', :A));
select pg_temp.refused('B adds a line to an order of A', format('insert into order_lines (order_id, shop_id, product_id, product_name, unit_price) values (%L, %L, ''x'', ''x'', 1)', :'order_id', :A));
select pg_temp.refused('B adds a line to A under its own shop', format('insert into order_lines (order_id, shop_id, product_id, product_name, unit_price) values (%L, ''20000000-0000-0000-0000-000000000000'', ''x'', ''x'', 1)', :'order_id'));

select pg_temp.act_as('0a');
select pg_temp.refused('a busy table is removed', 'delete from cafe_tables where number = 2');

select pg_temp.act_as('a1');
select pg_temp.refused('less cash than the total', format('select pay_order(%L, ''cash'', 40000)', :'order_id'));
select pg_temp.ok('staff take the payment', (select status from pay_order(:'order_id', 'cash', 50000)) = 'paid');
select pg_temp.refused('paying twice', format('select pay_order(%L, ''cash'', 50000)', :'order_id'));
select pg_temp.refused('adding to a paid order', format('insert into order_lines (order_id, shop_id, product_id, product_name, unit_price) values (%L, %L, ''x'', ''x'', 1)', :'order_id', :A));
select pg_temp.ok('the table is free again', (select id from open_order(:A, 2)) <> :'order_id');

reset role;
update orders set closed_at = now() - interval '1 hour' where id = :'order_id';
set role authenticated;
select pg_temp.ok('staff still see a paid order being made', (select count(*) = 1 from orders where id = :'order_id'));
update order_lines set status = 'done' where order_id = :'order_id';
select pg_temp.ok('staff do not see past sales', (select count(*) = 0 from orders where id = :'order_id'));
select pg_temp.act_as('0a');
select pg_temp.ok('the owner sees past sales', (select count(*) = 1 from orders where id = :'order_id'));

reset role;
set role anon;
select pg_temp.refused('nobody reads without signing in', 'select * from products');
select pg_temp.refused('nobody orders without signing in', format('select open_order(%L)', :A));
