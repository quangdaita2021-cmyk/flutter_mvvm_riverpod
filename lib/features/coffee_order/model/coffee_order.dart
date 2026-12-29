import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../generated/locale_keys.g.dart';
import 'order_line.dart';

part 'coffee_order.freezed.dart';
part 'coffee_order.g.dart';

enum OrderStatus { open, paid, cancelled }

enum PaymentMethod {
  cash(LocaleKeys.paymentCash),
  transfer(LocaleKeys.paymentTransfer);

  const PaymentMethod(this.labelKey);

  final String labelKey;
}

@freezed
abstract class CoffeeOrder with _$CoffeeOrder {
  const CoffeeOrder._();

  const factory CoffeeOrder({
    required String id,

    /// Restarts from 1 every day.
    required int number,

    /// Null for a takeaway order.
    int? tableNumber,

    /// The table's own name when the order was opened, if it had one.
    String? tableName,

    /// Only in a report that covers several shops.
    String? shopName,
    required DateTime createdAt,
    @Default([]) List<OrderLine> lines,
    @Default(OrderStatus.open) OrderStatus status,
    PaymentMethod? paymentMethod,
    int? cashReceived,
    DateTime? paidAt,
  }) = _CoffeeOrder;

  factory CoffeeOrder.fromJson(Map<String, dynamic> json) =>
      _$CoffeeOrderFromJson(json);

  int get total => lines.fold(0, (total, line) => total + line.total);

  int get itemCount => lines.fold(0, (count, line) => count + line.quantity);

  int get change => (cashReceived ?? total) - total;

  bool get isOpen => status == OrderStatus.open;

  bool get isPaid => status == OrderStatus.paid;

  bool get hasDraft => lines.any((line) => line.isDraft);

  Iterable<OrderLine> get preparingLines =>
      lines.where((line) => line.isPreparing);

  String get code => '#${number.toString().padLeft(3, '0')}';
}
