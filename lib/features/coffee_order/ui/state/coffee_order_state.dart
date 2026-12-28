import 'package:collection/collection.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../model/coffee_order.dart';

part 'coffee_order_state.freezed.dart';

@freezed
abstract class CoffeeOrderState with _$CoffeeOrderState {
  const CoffeeOrderState._();

  const factory CoffeeOrderState({
    @Default([]) List<CoffeeOrder> orders,

    /// The last change is on screen but could not be written to storage.
    @Default(false) bool isSaveFailed,
  }) = _CoffeeOrderState;

  CoffeeOrder? orderById(String? id) =>
      orders.firstWhereOrNull((order) => order.id == id);

  CoffeeOrder? openOrderOfTable(int tableNumber) => orders.firstWhereOrNull(
        (order) => order.isOpen && order.tableNumber == tableNumber,
      );

  List<CoffeeOrder> get openTakeaways => orders
      .where((order) => order.isOpen && order.tableNumber == null)
      .toList();

  /// Orders with something to make, the one waiting longest first.
  List<CoffeeOrder> get barQueue =>
      orders.where((order) => order.preparingLines.isNotEmpty).sortedBy(
          (order) => order.preparingLines.map((line) => line.sentAt!).min);
}
