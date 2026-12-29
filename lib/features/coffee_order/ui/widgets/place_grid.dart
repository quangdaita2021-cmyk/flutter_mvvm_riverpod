import 'dart:math';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../extensions/build_context_extension.dart';
import '../../../../extensions/currency_extension.dart';
import '../../../../generated/locale_keys.g.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_theme.dart';
import '../../../common/ui/widgets/material_ink_well.dart';
import '../../model/cafe_table.dart';
import '../../model/coffee_order.dart';
import '../state/coffee_order_state.dart';
import 'bean_tile.dart';
import 'order_label.dart';

/// Where an order goes: a table, or takeaway when [tableNumber] is null.
/// [orderId] is the order already open there.
typedef OrderPlace = ({String? orderId, int? tableNumber, String? tableName});

/// The open takeaway orders and all tables as a tiled floor: a pale tile is
/// free, a green one has guests, a yellow one waits for the bar.
class PlaceGrid extends StatelessWidget {
  const PlaceGrid({
    super.key,
    required this.state,
    required this.tables,
    required this.onSelected,
    this.hasTakeaways = true,
  });

  static const _maxTileSize = 152;

  final CoffeeOrderState state;
  final List<CafeTable> tables;
  final ValueChanged<OrderPlace> onSelected;
  final bool hasTakeaways;

  @override
  Widget build(BuildContext context) {
    final takeaways = hasTakeaways ? state.openTakeaways : <CoffeeOrder>[];
    final placeCount = takeaways.length + tables.length;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columnCount = (constraints.maxWidth / _maxTileSize).ceil();
        // Tiles are square. The floor goes on to the walls.
        final rowCount = max(
          (placeCount / columnCount).ceil(),
          (constraints.maxHeight * columnCount / constraints.maxWidth).ceil(),
        );
        return GridView.count(
          padding: EdgeInsets.zero,
          crossAxisCount: columnCount,
          mainAxisSpacing: 1,
          crossAxisSpacing: 1,
          children: [
            for (final order in takeaways)
              _PlaceTile(
                name: order.code,
                label: context.orderLabel(order),
                order: order,
                onTap: () => onSelected(
                  (orderId: order.id, tableNumber: null, tableName: null),
                ),
              ),
            for (final table in tables)
              _PlaceTile(
                name: table.name ?? '${table.number}',
                label: context.placeLabel(table.number, table.name),
                order: state.openOrderOfTable(table.number),
                onTap: () => onSelected(
                  (
                    orderId: state.openOrderOfTable(table.number)?.id,
                    tableNumber: table.number,
                    tableName: table.name,
                  ),
                ),
              ),
            for (var i = placeCount; i < rowCount * columnCount; i++)
              CustomPaint(
                painter: BeanTilePainter(
                  ground: context.secondaryWidgetColor,
                  motif: context.dividerColor,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _PlaceTile extends StatelessWidget {
  const _PlaceTile({
    required this.name,
    required this.label,
    required this.order,
    required this.onTap,
  });

  /// Short, as the tile is small.
  final String name;

  /// The full name, for screen readers.
  final String label;
  final CoffeeOrder? order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final order = this.order;
    final isWaiting = order != null && order.preparingLines.isNotEmpty;
    final (ground, motif, cup, ink) = switch (order) {
      null when context.isDarkMode => (
          AppColors.roast90,
          AppColors.roast80,
          AppColors.roast80,
          AppColors.porcelain,
        ),
      null => (
          AppColors.mono0,
          AppColors.jade20,
          AppColors.jade20,
          AppColors.jade100,
        ),
      _ when isWaiting => (
          AppColors.turmeric100,
          AppColors.brick100,
          AppColors.roast80,
          AppColors.roast100,
        ),
      _ => (
          AppColors.jade100,
          AppColors.jade80,
          AppColors.turmeric100,
          AppColors.mono0,
        ),
    };
    final isNumber = int.tryParse(name) != null;
    return CustomPaint(
      painter: BeanTilePainter(
        ground: ground,
        motif: motif,
        ringCenter: cup,
        hasBeans: false,
      ),
      child: MaterialInkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                name,
                semanticsLabel: label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: (isNumber ? AppTheme.display40 : AppTheme.title20)
                    .copyWith(color: ink),
              ),
              if (order == null)
                Text(
                  context.tr(LocaleKeys.tableEmpty),
                  style: AppTheme.body12.copyWith(
                    color: context.secondaryTextColor,
                  ),
                )
              else ...[
                Text(
                  order.total.toVnd(),
                  style: AppTheme.price16.copyWith(color: ink),
                ),
                Text(
                  isWaiting
                      ? context.tr(LocaleKeys.linePreparing)
                      : context.tr(
                          LocaleKeys.itemCount,
                          args: ['${order.itemCount}'],
                        ),
                  maxLines: 1,
                  style: AppTheme.label12.copyWith(color: ink),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
