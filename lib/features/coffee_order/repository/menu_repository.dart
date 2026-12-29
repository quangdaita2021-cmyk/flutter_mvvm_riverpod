import 'dart:convert';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../constants/constants.dart';
import '../model/product.dart';
import '../ui/view_model/session_view_model.dart';
import 'session_repository.dart';
import 'table_changes.dart';

part 'menu_repository.g.dart';

@Riverpod(keepAlive: true)
MenuRepository menuRepository(Ref ref) {
  final client = ref.watch(shopClientProvider);
  return client == null
      ? LocalMenuRepository()
      : SupabaseMenuRepository(client, ref.watch(currentShopProvider)?.id);
}

/// Where the shop's menu is kept.
abstract class MenuRepository {
  const MenuRepository();

  Future<List<Product>> getProducts();

  /// Fires when another device changed the menu.
  Stream<void> get changes;

  /// Replaces the product with the same id, or adds [product].
  Future<void> saveProduct(Product product);

  Future<void> removeProduct(String id);

  List<Topping> getToppings() => _toppings;
}

/// Keeps the menu on this device only, starting from [sampleProducts].
class LocalMenuRepository extends MenuRepository {
  @override
  Stream<void> get changes => const Stream.empty();

  @override
  Future<List<Product>> getProducts() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(Constants.coffeeMenuKey);
    if (data == null) return sampleProducts;
    return (jsonDecode(data) as List)
        .map((json) => Product.fromJson(json))
        .toList();
  }

  @override
  Future<void> saveProduct(Product product) async {
    final products = [...await getProducts()];
    final index = products.indexWhere((it) => it.id == product.id);
    if (index < 0) {
      products.add(product);
    } else {
      products[index] = product;
    }
    await _write(products);
  }

  @override
  Future<void> removeProduct(String id) async =>
      _write((await getProducts()).where((it) => it.id != id).toList());

  Future<void> _write(List<Product> products) async {
    final prefs = await SharedPreferences.getInstance();
    final isSaved = await prefs.setString(
      Constants.coffeeMenuKey,
      jsonEncode(products),
    );
    if (!isSaved) throw Exception('Failed to save menu');
  }
}

/// Shares the menu between all devices of the shop.
class SupabaseMenuRepository extends MenuRepository {
  const SupabaseMenuRepository(this._client, this._shopId);

  final SupabaseClient _client;
  final String? _shopId;

  @override
  Stream<void> get changes => _client.tableChanges('products');

  @override
  Future<List<Product>> getProducts() async {
    final shopId = _shopId;
    if (shopId == null) return [];
    final rows = await _client
        .from('products')
        .select()
        .eq('shop_id', shopId)
        .order('position', ascending: true)
        .order('created_at', ascending: true);
    return [
      for (final row in rows)
        Product(
          id: row['id'],
          name: row['name'],
          category: ProductCategory.values.byName(row['category']),
          price: row['price'],
          image: row['image'],
          isAvailable: row['is_available'],
        ),
    ];
  }

  @override
  Future<void> saveProduct(Product product) => _client.from('products').upsert({
        'shop_id': _shopId,
        'id': product.id,
        'name': product.name,
        'category': product.category.name,
        'price': product.price,
        'image': product.image,
        'is_available': product.isAvailable,
      });

  @override
  Future<void> removeProduct(String id) =>
      _client.from('products').delete().eq('shop_id', _shopId!).eq('id', id);
}

const _toppings = [
  Topping(id: 'tran-chau', name: 'Trân châu', price: 7000),
  Topping(id: 'thach', name: 'Thạch cà phê', price: 7000),
  Topping(id: 'kem-muoi', name: 'Kem muối', price: 10000),
  Topping(id: 'shot', name: 'Thêm shot espresso', price: 10000),
];

/// The menu before the shop has changed anything.
const sampleProducts = [
  Product(
    id: 'ca-phe-den',
    name: 'Cà phê đen',
    category: ProductCategory.coffee,
    price: 25000,
    image: 'assets/images/menu/ca-phe-den.webp',
  ),
  Product(
    id: 'ca-phe-sua',
    name: 'Cà phê sữa',
    category: ProductCategory.coffee,
    price: 29000,
    image: 'assets/images/menu/ca-phe-sua.webp',
  ),
  Product(
    id: 'bac-xiu',
    name: 'Bạc xỉu',
    category: ProductCategory.coffee,
    price: 32000,
    image: 'assets/images/menu/bac-xiu.webp',
  ),
  Product(
    id: 'ca-phe-muoi',
    name: 'Cà phê muối',
    category: ProductCategory.coffee,
    price: 35000,
    image: 'assets/images/menu/ca-phe-muoi.webp',
  ),
  Product(
    id: 'tra-dao',
    name: 'Trà đào cam sả',
    category: ProductCategory.tea,
    price: 39000,
    image: 'assets/images/menu/tra-dao.webp',
  ),
  Product(
    id: 'tra-vai',
    name: 'Trà vải',
    category: ProductCategory.tea,
    price: 39000,
    image: 'assets/images/menu/tra-vai.webp',
  ),
  Product(
    id: 'tra-sen',
    name: 'Trà sen vàng',
    category: ProductCategory.tea,
    price: 42000,
    image: 'assets/images/menu/tra-sen.webp',
  ),
  Product(
    id: 'tra-sua',
    name: 'Trà sữa trân châu',
    category: ProductCategory.tea,
    price: 40000,
    image: 'assets/images/menu/tra-sua.webp',
  ),
  Product(
    id: 'matcha-da-xay',
    name: 'Matcha đá xay',
    category: ProductCategory.blended,
    price: 49000,
    image: 'assets/images/menu/matcha-da-xay.webp',
  ),
  Product(
    id: 'socola-da-xay',
    name: 'Socola đá xay',
    category: ProductCategory.blended,
    price: 49000,
    image: 'assets/images/menu/socola-da-xay.webp',
  ),
  Product(
    id: 'sinh-to-bo',
    name: 'Sinh tố bơ',
    category: ProductCategory.blended,
    price: 45000,
    image: 'assets/images/menu/sinh-to-bo.webp',
  ),
  Product(
    id: 'croissant',
    name: 'Croissant bơ',
    category: ProductCategory.cake,
    price: 32000,
    image: 'assets/images/menu/croissant.webp',
  ),
  Product(
    id: 'tiramisu',
    name: 'Tiramisu',
    category: ProductCategory.cake,
    price: 45000,
    image: 'assets/images/menu/tiramisu.webp',
  ),
];
