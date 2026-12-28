import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../extensions/build_context_extension.dart';
import '../../../generated/locale_keys.g.dart';
import '../../../routing/routes.dart';
import '../../../theme/app_theme.dart';
import '../../common/ui/widgets/common_error.dart';
import '../../common/ui/widgets/loading.dart';
import '../model/cafe_table.dart';
import 'state/coffee_order_state.dart';
import 'view_model/coffee_order_view_model.dart';
import 'view_model/owner_view_model.dart';
import 'view_model/table_view_model.dart';
import 'widgets/header_button.dart';
import 'widgets/order_label.dart';
import 'widgets/place_grid.dart';
import 'widgets/screen_header.dart';
import 'widgets/table_edit_sheet.dart';

/// The shop's tables. Tapping one opens its order, or changes the table while
/// editing.
class TablesScreen extends ConsumerStatefulWidget {
  const TablesScreen({super.key});

  @override
  ConsumerState createState() => _TablesScreenState();
}

class _TablesScreenState extends ConsumerState<TablesScreen> {
  bool _isEditing = false;

  TableViewModel get _viewModel => ref.read(tableViewModelProvider.notifier);

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(coffeeOrderViewModelProvider);
    final tables = ref.watch(tableViewModelProvider);
    return Scaffold(
      backgroundColor: context.secondaryBackgroundColor,
      body: orders.hasError || tables.hasError
          ? const CommonError()
          : orders.hasValue && tables.hasValue
              ? _buildTables(orders.requireValue, tables.requireValue)
              : const Center(child: Loading()),
    );
  }

  Widget _buildTables(CoffeeOrderState state, List<CafeTable> tables) {
    final isOwner = ref.watch(isOwnerProvider);
    final isEditing = _isEditing && isOwner;
    final busyCount =
        tables.where((it) => state.openOrderOfTable(it.number) != null).length;

    return Column(
      children: [
        ScreenHeader(
          title: context.tr(LocaleKeys.menuTables),
          subtitle: isEditing
              ? context.tr(LocaleKeys.tableEditHint)
              : context.tr(
                  LocaleKeys.tableSubtitle,
                  args: ['$busyCount', '${tables.length}'],
                ),
          action: isEditing ? _buildEditActions() : _buildActions(isOwner),
        ),
        Expanded(
          child: PlaceGrid(
            state: state,
            tables: tables,
            hasTakeaways: !isEditing,
            onSelected: isEditing ? _editPlace : _open,
          ),
        ),
      ],
    );
  }

  Widget _buildActions(bool isOwner) => Row(
        children: [
          if (isOwner)
            IconButton(
              tooltip: context.tr(LocaleKeys.editTables),
              onPressed: () => setState(() => _isEditing = true),
              icon: const Icon(Icons.edit),
            ),
          HeaderButton(
            iconData: Icons.shopping_bag,
            label: context.tr(LocaleKeys.newTakeaway),
            onPressed: () => context.push(Routes.coffeeOrder),
          ),
        ],
      );

  Widget _buildEditActions() => Row(
        children: [
          TextButton(
            onPressed: () => setState(() => _isEditing = false),
            child: Text(
              context.tr(LocaleKeys.lineDone),
              style: AppTheme.title14,
            ),
          ),
          HeaderButton(
            iconData: Icons.add,
            label: context.tr(LocaleKeys.addTable),
            onPressed: () => _edit(
              CafeTable(number: _viewModel.nextNumber),
              isNew: true,
            ),
          ),
        ],
      );

  void _open(OrderPlace place) => context.push(
        Routes.coffeeOrder,
        extra: {
          'orderId': place.orderId,
          'tableNumber': place.tableNumber,
          'tableName': place.tableName,
        },
      );

  void _editPlace(OrderPlace place) {
    // Its open order could no longer be reached from the table.
    if (place.orderId != null) {
      context.showWarningSnackBar(context.tr(LocaleKeys.tableBusy));
      return;
    }
    _edit(
      CafeTable(number: place.tableNumber!, name: place.tableName),
      isNew: false,
    );
  }

  Future<void> _edit(CafeTable table, {required bool isNew}) async {
    // A warning still showing would cover the sheet's buttons.
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    final tables = ref.read(tableViewModelProvider).value ?? [];
    final edit = await showModalBottomSheet<TableEdit>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.primaryBackgroundColor,
      builder: (_) => TableEditSheet(
        table: table,
        isNew: isNew,
        takenNames: {
          for (final other in tables)
            if (other.number != table.number)
              context.placeLabel(other.number, other.name),
        },
      ),
    );
    if (edit == null) return;
    final isSaved = edit.isRemoved
        ? await _viewModel.remove(table.number)
        : await _viewModel.save(edit.table);
    if (!mounted || isSaved) return;
    context.showErrorSnackBar(context.tr(LocaleKeys.tableSaveFailed));
  }
}
