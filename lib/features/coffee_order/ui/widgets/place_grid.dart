import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../extensions/build_context_extension.dart';
import '../../../../extensions/currency_extension.dart';
import '../../../../generated/locale_keys.g.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_theme.dart';
import '../../model/cafe_table.dart';
import '../../model/coffee_order.dart';
import '../state/coffee_order_state.dart';
import 'order_label.dart';
import 'surface_card.dart';

/// Where an order goes: a table, or takeaway when [tableNumber] is null.
/// [orderId] is the order already open there.
typedef OrderPlace = ({String? orderId, int? tableNumber, String? tableName});

/// The open takeaway orders and all tables, with what is open at each.
class PlaceGrid extends StatelessWidget {
  const PlaceGrid({
    super.key,
    required this.state,
    required this.tables,
    required this.onSelected,
    this.hasTakeaways = true,
  });

  final CoffeeOrderState state;
  final List<CafeTable> tables;
  final ValueChanged<OrderPlace> onSelected;
  final bool hasTakeaways;

  @override
  Widget build(BuildContext context) {
    return GridView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 180,
        mainAxisExtent: 112,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      children: [
        if (hasTakeaways)
          for (final order in state.openTakeaways)
            _PlaceCard(
              title: context.orderLabel(order),
              order: order,
              onTap: () => onSelected(
                (orderId: order.id, tableNumber: null, tableName: null),
              ),
            ),
        for (final table in tables)
          _PlaceCard(
            title: context.placeLabel(table.number, table.name),
            order: state.openOrderOfTable(table.number),
            onTap: () => onSelected(
              (
                orderId: state.openOrderOfTable(table.number)?.id,
                tableNumber: table.number,
                tableName: table.name,
              ),
            ),
          ),
      ],
    );
  }
}

class _PlaceCard extends StatelessWidget {
  const _PlaceCard({
    required this.title,
    required this.order,
    required this.onTap,
  });

  final String title;
  final CoffeeOrder? order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final order = this.order;
    // The yellow stays the same in dark mode, so its text stays dark too.
    final textColor =
        order == null ? context.primaryTextColor : AppColors.mono100;
    return SurfaceCard(
      color: order == null ? null : AppColors.cempedak60,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.title16.copyWith(color: textColor),
          ),
          const Spacer(),
          if (order == null)
            Text(
              context.tr(LocaleKeys.tableEmpty),
              style: AppTheme.body14.copyWith(
                color: context.secondaryTextColor,
              ),
            )
          else ...[
            Text(
              context.tr(LocaleKeys.itemCount, args: ['${order.itemCount}']),
              style: AppTheme.body12.copyWith(color: textColor),
            ),
            Text(
              order.total.toVnd(),
              style: AppTheme.title16.copyWith(color: textColor),
            ),
          ],
        ],
      ),
    );
  }
}
