import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../extensions/build_context_extension.dart';
import '../../../generated/locale_keys.g.dart';
import '../../../routing/routes.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_theme.dart';
import '../../common/ui/widgets/common_dialog.dart';
import '../../common/ui/widgets/common_error.dart';
import '../../common/ui/widgets/loading.dart';
import '../model/order_line.dart';
import '../model/product.dart';
import '../repository/menu_repository.dart';
import 'view_model/coffee_order_view_model.dart';
import 'view_model/menu_view_model.dart';
import 'widgets/cart_bar.dart';
import 'widgets/order_label.dart';
import 'widgets/place_grid.dart';
import 'widgets/place_picker_sheet.dart';
import 'widgets/product_edit_sheet.dart';
import 'widgets/product_grid.dart';
import 'widgets/product_options_sheet.dart';
import 'widgets/screen_header.dart';

/// The shop's menu. Tapping a product orders it for a table, or changes it
/// while editing.
class MenuScreen extends ConsumerStatefulWidget {
  const MenuScreen({super.key});

  @override
  ConsumerState createState() => _MenuScreenState();
}

class _MenuScreenState extends ConsumerState<MenuScreen> {
  bool _isEditing = false;

  /// The order that the next products go to; null asks for the table first.
  String? _orderId;

  MenuViewModel get _viewModel => ref.read(menuViewModelProvider.notifier);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.secondaryBackgroundColor,
      body: ref.watch(menuViewModelProvider).when(
            data: _buildMenu,
            loading: () => const Center(child: Loading()),
            error: (_, __) => const CommonError(),
          ),
    );
  }

  Widget _buildMenu(List<Product> products) => Column(
        children: [
          ScreenHeader(
            title: context.tr(LocaleKeys.menuProducts),
            subtitle: context.tr(
              _isEditing ? LocaleKeys.menuEditHint : LocaleKeys.menuOrderHint,
            ),
            action: _isEditing ? _buildEditActions() : _buildEditButton(),
          ),
          Expanded(
            child: ProductGrid(
              products: products,
              onTap: _isEditing ? _edit : _order,
              canTapSoldOut: _isEditing,
            ),
          ),
          if (!_isEditing) _buildCartBar(),
        ],
      );

  Widget _buildEditButton() => TextButton.icon(
        onPressed: () => setState(() => _isEditing = true),
        icon: const Icon(Icons.edit),
        label: Text(context.tr(LocaleKeys.editMenu), style: AppTheme.title14),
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
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.blueberry100,
              foregroundColor: AppColors.mono0,
              padding: const EdgeInsets.all(16),
            ),
            onPressed: _edit,
            icon: const Icon(Icons.add),
            label: Text(
              context.tr(LocaleKeys.addProduct),
              style: AppTheme.title14,
            ),
          ),
        ],
      );

  Widget _buildCartBar() {
    final order = ref.watch(
      coffeeOrderViewModelProvider
          .select((it) => it.value?.orderById(_orderId)),
    );
    if (order == null || !order.isOpen) return const SizedBox.shrink();
    return CartBar(
      place: context.orderLabel(order),
      itemCount: order.itemCount,
      total: order.total,
      onTap: () {
        setState(() => _orderId = null);
        context.push(
          Routes.coffeeOrder,
          extra: {'orderId': order.id, 'tableNumber': order.tableNumber},
        );
      },
      onClose: () => setState(() => _orderId = null),
    );
  }

  Future<void> _order(Product product) async {
    final line = await showModalBottomSheet<OrderLine>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.primaryBackgroundColor,
      builder: (_) => ProductOptionsSheet(
        product: product,
        toppings: ref.read(menuRepositoryProvider).getToppings(),
      ),
    );
    if (line == null || !mounted) return;

    final place = await _currentPlace();
    if (place == null) return;
    final orderId = await ref
        .read(coffeeOrderViewModelProvider.notifier)
        .addLine(line, orderId: place.orderId, tableNumber: place.tableNumber);
    if (mounted) setState(() => _orderId = orderId);
  }

  /// The place of the order being taken, or the one picked now.
  Future<OrderPlace?> _currentPlace() async {
    final order =
        ref.read(coffeeOrderViewModelProvider).value?.orderById(_orderId);
    if (order != null && order.isOpen) {
      return (orderId: order.id, tableNumber: order.tableNumber);
    }
    return showModalBottomSheet<OrderPlace>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      clipBehavior: Clip.antiAlias,
      builder: (_) => const PlacePickerSheet(),
    );
  }

  Future<void> _edit([Product? product]) async {
    final edit = await showModalBottomSheet<ProductEdit>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.primaryBackgroundColor,
      builder: (_) => ProductEditSheet(product: product),
    );
    if (edit == null || !mounted) return;
    if (edit.isRemoved) {
      _confirmRemove(edit.product);
    } else {
      _showResult(await _viewModel.save(edit.product));
    }
  }

  void _confirmRemove(Product product) {
    showDialog<void>(
      context: context,
      builder: (_) => CommonDialog(
        title: context.tr(LocaleKeys.removeProduct),
        content: context.tr(
          LocaleKeys.removeProductConfirm,
          args: [product.name],
        ),
        primaryButtonLabel: context.tr(LocaleKeys.removeProduct),
        primaryButtonBackground: AppColors.rambutan100,
        primaryButtonAction: () async =>
            _showResult(await _viewModel.remove(product.id)),
        secondaryButtonLabel: context.tr(LocaleKeys.keepOrder),
      ),
    );
  }

  void _showResult(bool isSaved) {
    if (!mounted || isSaved) return;
    context.showErrorSnackBar(context.tr(LocaleKeys.menuSaveFailed));
  }
}
