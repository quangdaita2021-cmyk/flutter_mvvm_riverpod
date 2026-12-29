import 'package:freezed_annotation/freezed_annotation.dart';

import 'drink_options.dart';
import 'product.dart';

part 'order_line.freezed.dart';
part 'order_line.g.dart';

enum OrderLineStatus {
  /// Still in the cart: can be changed or removed.
  draft,

  /// Sent to the bar.
  preparing,

  /// Finished by the bar.
  done,
}

@freezed
abstract class OrderLine with _$OrderLine {
  const OrderLine._();

  const factory OrderLine({
    required String id,
    required Product product,
    DrinkOptions? options,
    @Default('') String note,
    @Default(1) int quantity,
    @Default(OrderLineStatus.draft) OrderLineStatus status,
    DateTime? sentAt,
  }) = _OrderLine;

  factory OrderLine.fromJson(Map<String, dynamic> json) =>
      _$OrderLineFromJson(json);

  int get unitPrice => product.price + (options?.extraPrice ?? 0);

  int get total => unitPrice * quantity;

  bool get isDraft => status == OrderLineStatus.draft;

  bool get isPreparing => status == OrderLineStatus.preparing;

  /// Whether [other] is the same item made the same way, so that the two can
  /// share one line.
  bool isSameItemAs(OrderLine other) =>
      product == other.product &&
      options == other.options &&
      note == other.note;
}
