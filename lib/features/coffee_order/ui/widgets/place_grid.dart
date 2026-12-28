import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../extensions/build_context_extension.dart';
import '../../../../extensions/currency_extension.dart';
import '../../../../generated/locale_keys.g.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_theme.dart';
import '../../model/coffee_order.dart';
import '../state/coffee_order_state.dart';
import 'order_label.dart';
import 'surface_card.dart';

/// Where an order goes: a table, or takeaway when [tableNumber] is null.
/// [orderId] is the order already open there.
typedef OrderPlace = ({String? orderId, int? tableNumber});

/// The open takeaway orders and all tables, with what is open at each.
class PlaceGrid extends StatelessWidget {
  const PlaceGrid({
    super.key,
    required this.state,
    required this.tableCount,
    required this.onSelected,
  });

  final CoffeeOrderState state;
  final int tableCount;
  final ValueChanged<OrderPlace> onSelected;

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
        for (final order in state.openTakeaways)
          _PlaceCard(
            title: context.orderLabel(order),
            order: order,
            onTap: () => onSelected((orderId: order.id, tableNumber: null)),
          ),
        for (var table = 1; table <= tableCount; table++)
          _PlaceCard(
            title: context.placeLabel(table),
            order: state.openOrderOfTable(table),
            onTap: () => onSelected(
              (
                orderId: state.openOrderOfTable(table)?.id,
                tableNumber: table,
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
