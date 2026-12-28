import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../constants/constants.dart';
import '../../model/product.dart';
import '../../repository/menu_repository.dart';

part 'menu_view_model.g.dart';

@Riverpod(keepAlive: true)
class MenuViewModel extends _$MenuViewModel {
  late MenuRepository _repository;

  @override
  Future<List<Product>> build() {
    _repository = ref.watch(menuRepositoryProvider);
    return _repository.getProducts();
  }

  /// Replaces the product with the same id, or adds [product] to the menu.
  /// Returns whether the menu was saved.
  Future<bool> save(Product product) async {
    final products = [...await future];
    final index = products.indexWhere((it) => it.id == product.id);
    if (index < 0) {
      products.add(product);
    } else {
      products[index] = product;
    }
    return _save(products);
  }

  /// Orders keep their own copy of the product, so old ones do not change.
  Future<bool> remove(String productId) async =>
      _save((await future).where((it) => it.id != productId).toList());

  Future<bool> _save(List<Product> products) async {
    try {
      await _repository.saveProducts(products);
      state = AsyncData(products);
      return true;
    } catch (error) {
      debugPrint('${Constants.tag} [MenuViewModel._save] Error: $error');
      return false;
    }
  }
}
