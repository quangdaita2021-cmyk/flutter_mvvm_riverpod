import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../model/product.dart';

part 'menu_repository.g.dart';

@riverpod
MenuRepository menuRepository(Ref ref) => const MenuRepository();

/// Sample menu, until the shop's own menu is loaded from its storage.
class MenuRepository {
  const MenuRepository();

  int get tableCount => 12;

  List<Product> getProducts() => const [
        Product(
          id: 'ca-phe-den',
          name: 'Cà phê đen',
          category: ProductCategory.coffee,
          price: 25000,
        ),
        Product(
          id: 'ca-phe-sua',
          name: 'Cà phê sữa',
          category: ProductCategory.coffee,
          price: 29000,
        ),
        Product(
          id: 'bac-xiu',
          name: 'Bạc xỉu',
          category: ProductCategory.coffee,
          price: 32000,
        ),
        Product(
          id: 'ca-phe-muoi',
          name: 'Cà phê muối',
          category: ProductCategory.coffee,
          price: 35000,
        ),
        Product(
          id: 'tra-dao',
          name: 'Trà đào cam sả',
          category: ProductCategory.tea,
          price: 39000,
        ),
        Product(
          id: 'tra-vai',
          name: 'Trà vải',
          category: ProductCategory.tea,
          price: 39000,
        ),
        Product(
          id: 'tra-sen',
          name: 'Trà sen vàng',
          category: ProductCategory.tea,
          price: 42000,
        ),
        Product(
          id: 'tra-sua',
          name: 'Trà sữa trân châu',
          category: ProductCategory.tea,
          price: 40000,
        ),
        Product(
          id: 'matcha-da-xay',
          name: 'Matcha đá xay',
          category: ProductCategory.blended,
          price: 49000,
        ),
        Product(
          id: 'socola-da-xay',
          name: 'Socola đá xay',
          category: ProductCategory.blended,
          price: 49000,
        ),
        Product(
          id: 'sinh-to-bo',
          name: 'Sinh tố bơ',
          category: ProductCategory.blended,
          price: 45000,
        ),
        Product(
          id: 'croissant',
          name: 'Croissant bơ',
          category: ProductCategory.cake,
          price: 32000,
        ),
        Product(
          id: 'tiramisu',
          name: 'Tiramisu',
          category: ProductCategory.cake,
          price: 45000,
        ),
      ];

  List<Topping> getToppings() => const [
        Topping(id: 'tran-chau', name: 'Trân châu', price: 7000),
        Topping(id: 'thach', name: 'Thạch cà phê', price: 7000),
        Topping(id: 'kem-muoi', name: 'Kem muối', price: 10000),
        Topping(id: 'shot', name: 'Thêm shot espresso', price: 10000),
      ];
}
