import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../generated/locale_keys.g.dart';
import '../../model/coffee_order.dart';
import '../../model/drink_options.dart';

extension OrderLabelExtension on BuildContext {
  String placeLabel(int? tableNumber, [String? tableName]) =>
      tableNumber == null
          ? tr(LocaleKeys.takeaway)
          : tableName ?? tr(LocaleKeys.tableName, args: ['$tableNumber']);

  String orderLabel(CoffeeOrder order) =>
      '${placeLabel(order.tableNumber, order.tableName)} • ${order.code}';

  /// Only what differs from a normal small drink, except the size, which the
  /// bar always needs.
  String optionsLabel(DrinkOptions options) => [
        options.size.label,
        if (options.sugar != SugarLevel.normal) tr(options.sugar.labelKey),
        if (options.ice != IceLevel.normal) tr(options.ice.labelKey),
        for (final topping in options.toppings) topping.name,
      ].join(' • ');
}
