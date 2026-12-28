import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../extensions/build_context_extension.dart';
import '../../../extensions/currency_extension.dart';
import '../../../generated/locale_keys.g.dart';
import '../../../routing/routes.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_theme.dart';
import '../../common/ui/widgets/common_error.dart';
import '../../common/ui/widgets/loading.dart';
import '../model/coffee_order.dart';
import '../repository/menu_repository.dart';
import 'state/coffee_order_state.dart';
import 'view_model/coffee_order_view_model.dart';
import 'widgets/order_label.dart';
import 'widgets/screen_header.dart';
import 'widgets/surface_card.dart';

class TablesScreen extends ConsumerWidget {
  const TablesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: context.secondaryBackgroundColor,
      body: ref.watch(coffeeOrderViewModelProvider).when(
            data: (state) => _buildTables(context, ref, state),
            loading: () => const Center(child: Loading()),
            error: (_, __) => const CommonError(),
          ),
    );
  }

  Widget _buildTables(
    BuildContext context,
    WidgetRef ref,
    CoffeeOrderState state,
  ) {
    final tableCount = ref.watch(menuRepositoryProvider).tableCount;
    final tables = [for (var i = 1; i <= tableCount; i++) i];
    final busyCount =
        tables.where((it) => state.openOrderOfTable(it) != null).length;

    return Column(
      children: [
        ScreenHeader(
          title: context.tr(LocaleKeys.menuTables),
          subtitle: context.tr(
            LocaleKeys.tableSubtitle,
            args: ['$busyCount', '$tableCount'],
          ),
          action: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.blueberry100,
              foregroundColor: AppColors.mono0,
              padding: const EdgeInsets.all(16),
            ),
            onPressed: () => context.push(Routes.coffeeOrder),
            icon: const Icon(Icons.shopping_bag),
            label: Text(
              context.tr(LocaleKeys.newTakeaway),
              style: AppTheme.title14,
            ),
          ),
        ),
        Expanded(
          child: GridView(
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
                  onTap: () => context.push(
                    Routes.coffeeOrder,
                    extra: {'orderId': order.id},
                  ),
                ),
              for (final table in tables)
                _PlaceCard(
                  title: context.placeLabel(table),
                  order: state.openOrderOfTable(table),
                  onTap: () => context.push(
                    Routes.coffeeOrder,
                    extra: {
                      'orderId': state.openOrderOfTable(table)?.id,
                      'tableNumber': table,
                    },
                  ),
                ),
            ],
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
