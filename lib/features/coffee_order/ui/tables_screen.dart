import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../extensions/build_context_extension.dart';
import '../../../generated/locale_keys.g.dart';
import '../../../routing/routes.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_theme.dart';
import '../../common/ui/widgets/common_error.dart';
import '../../common/ui/widgets/loading.dart';
import '../repository/menu_repository.dart';
import 'state/coffee_order_state.dart';
import 'view_model/coffee_order_view_model.dart';
import 'widgets/place_grid.dart';
import 'widgets/screen_header.dart';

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
          child: PlaceGrid(
            state: state,
            tableCount: tableCount,
            onSelected: (place) => context.push(
              Routes.coffeeOrder,
              extra: {
                'orderId': place.orderId,
                'tableNumber': place.tableNumber,
              },
            ),
          ),
        ),
      ],
    );
  }
}
