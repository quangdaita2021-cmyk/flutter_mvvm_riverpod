import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../extensions/build_context_extension.dart';
import '../../../../generated/locale_keys.g.dart';
import '../../../../theme/app_theme.dart';
import '../../../common/ui/widgets/secondary_button.dart';
import '../view_model/coffee_order_view_model.dart';
import '../view_model/table_view_model.dart';
import 'place_grid.dart';

/// Pops with the [OrderPlace] to order for, or null when dismissed.
class PlacePickerSheet extends ConsumerWidget {
  const PlacePickerSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(coffeeOrderViewModelProvider).value;
    void select(OrderPlace place) => Navigator.pop(context, place);

    return ColoredBox(
      color: context.secondaryBackgroundColor,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.8,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
              child: Text(
                context.tr(LocaleKeys.choosePlace),
                style: AppTheme.title20.copyWith(
                  color: context.primaryTextColor,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: SecondaryButton(
                text: context.tr(LocaleKeys.newTakeaway),
                icon: Icon(Icons.shopping_bag, color: context.primaryTextColor),
                onPressed: () => select(
                  (orderId: null, tableNumber: null, tableName: null),
                ),
              ),
            ),
            if (state != null)
              Expanded(
                child: PlaceGrid(
                  state: state,
                  tables: ref.watch(tableViewModelProvider).value ?? [],
                  onSelected: select,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
