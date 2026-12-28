-- Two shops to try the app with. Both belong to one owner, and each has its own
-- waiter. Create the three accounts first (Authentication > Users), change the
-- emails here to theirs, then run this once in the SQL editor.
do $$
declare
  v_owner text := 'chu@example.com';
  v_shop_1 uuid := private.create_shop('Quán 1', v_owner);
  v_shop_2 uuid := private.create_shop('Quán 2', v_owner);
begin
  perform private.add_member(v_shop_1, 'nhanvien1@example.com', 'staff');
  perform private.add_member(v_shop_2, 'nhanvien2@example.com', 'staff');

  insert into public.products
    (shop_id, id, name, category, price, image, position)
  select shop_id, menu.* from unnest(array[v_shop_1, v_shop_2]) as shop_id,
    (values
      ('ca-phe-den', 'Cà phê đen', 'coffee', 25000, 'assets/images/menu/ca-phe-den.webp', 0),
      ('ca-phe-sua', 'Cà phê sữa', 'coffee', 29000, 'assets/images/menu/ca-phe-sua.webp', 1),
      ('bac-xiu', 'Bạc xỉu', 'coffee', 32000, 'assets/images/menu/bac-xiu.webp', 2),
      ('ca-phe-muoi', 'Cà phê muối', 'coffee', 35000, 'assets/images/menu/ca-phe-muoi.webp', 3),
      ('tra-dao', 'Trà đào cam sả', 'tea', 39000, 'assets/images/menu/tra-dao.webp', 4),
      ('tra-vai', 'Trà vải', 'tea', 39000, 'assets/images/menu/tra-vai.webp', 5),
      ('tra-sen', 'Trà sen vàng', 'tea', 42000, 'assets/images/menu/tra-sen.webp', 6),
      ('tra-sua', 'Trà sữa trân châu', 'tea', 40000, 'assets/images/menu/tra-sua.webp', 7),
      ('matcha-da-xay', 'Matcha đá xay', 'blended', 49000, 'assets/images/menu/matcha-da-xay.webp', 8),
      ('socola-da-xay', 'Socola đá xay', 'blended', 49000, 'assets/images/menu/socola-da-xay.webp', 9),
      ('sinh-to-bo', 'Sinh tố bơ', 'blended', 45000, 'assets/images/menu/sinh-to-bo.webp', 10),
      ('croissant', 'Croissant bơ', 'cake', 32000, 'assets/images/menu/croissant.webp', 11),
      ('tiramisu', 'Tiramisu', 'cake', 45000, 'assets/images/menu/tiramisu.webp', 12)
    ) as menu;
end;
$$;
