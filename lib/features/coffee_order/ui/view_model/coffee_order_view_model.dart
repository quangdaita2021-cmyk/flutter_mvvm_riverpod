import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../constants/constants.dart';
import '../../model/coffee_order.dart';
import '../../model/order_line.dart';
import '../../repository/order_repository.dart';
import '../state/coffee_order_state.dart';

part 'coffee_order_view_model.g.dart';

@Riverpod(keepAlive: true)
class CoffeeOrderViewModel extends _$CoffeeOrderViewModel {
  late OrderRepository _repository;

  @override
  Future<CoffeeOrderState> build() async {
    _repository = ref.watch(orderRepositoryProvider);
    final subscription = _repository.changes.listen(
      (orders) => state = AsyncData(CoffeeOrderState(orders: orders)),
    );
    ref.onDispose(subscription.cancel);
    return CoffeeOrderState(orders: await _repository.getOrders());
  }

  /// Returns the id of the order that holds the line, or null when it could not
  /// be saved.
  Future<String?> addLine(
    OrderLine line, {
    String? orderId,
    int? tableNumber,
    String? tableName,
  }) async {
    String? id;
    await _run(
      () async => id = await _repository.addLine(
        line,
        orderId: orderId,
        tableNumber: tableNumber,
        tableName: tableName,
      ),
    );
    return id;
  }

  Future<bool> changeQuantity(String orderId, String lineId, int quantity) =>
      _run(() => _repository.changeQuantity(orderId, lineId, quantity));

  Future<bool> sendToBar(String orderId) =>
      _run(() => _repository.sendToBar(orderId));

  Future<bool> completeLines(String orderId, {String? lineId}) =>
      _run(() => _repository.completeLines(orderId, lineId: lineId));

  Future<bool> pay(
    String orderId, {
    required PaymentMethod method,
    int? cashReceived,
  }) =>
      _run(
        () => _repository.pay(
          orderId,
          method: method,
          cashReceived: cashReceived,
        ),
      );

  Future<bool> cancel(String orderId) =>
      _run(() => _repository.cancel(orderId));

  /// Returns whether the change was saved.
  Future<bool> _run(Future<void> Function() change) async {
    final current = await future;
    if (current.isSaveFailed) {
      state = AsyncData(current.copyWith(isSaveFailed: false));
    }
    try {
      await change();
      return true;
    } catch (error) {
      debugPrint('${Constants.tag} [CoffeeOrderViewModel] Error: $error');
      state = AsyncData(state.requireValue.copyWith(isSaveFailed: true));
      return false;
    }
  }
}
