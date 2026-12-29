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
    final subscription = _repository.changes.listen((_) => _reload());
    ref.onDispose(subscription.cancel);
    return _repository.getProducts();
  }

  /// Replaces the product with the same id, or adds [product]. Returns whether it
  /// was saved.
  Future<bool> save(Product product) =>
      _run(() => _repository.saveProduct(product));

  /// Orders keep their own copy of the product, so old ones do not change.
  Future<bool> remove(String productId) =>
      _run(() => _repository.removeProduct(productId));

  Future<bool> _run(Future<void> Function() change) async {
    try {
      await change();
      await _reload();
      return true;
    } catch (error) {
      debugPrint('${Constants.tag} [MenuViewModel] Error: $error');
      return false;
    }
  }

  Future<void> _reload() async {
    final menu = await _repository.getProducts();
    if (ref.mounted) state = AsyncData(menu);
  }
}
