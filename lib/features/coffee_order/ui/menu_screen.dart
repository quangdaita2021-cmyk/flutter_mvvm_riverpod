import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../extensions/build_context_extension.dart';
import '../../../generated/locale_keys.g.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_theme.dart';
import '../../common/ui/widgets/common_dialog.dart';
import '../../common/ui/widgets/common_error.dart';
import '../../common/ui/widgets/loading.dart';
import '../model/product.dart';
import 'view_model/menu_view_model.dart';
import 'widgets/product_edit_sheet.dart';
import 'widgets/product_grid.dart';
import 'widgets/screen_header.dart';

/// The shop's menu: what is sold and for how much.
class MenuScreen extends ConsumerStatefulWidget {
  const MenuScreen({super.key});

  @override
  ConsumerState createState() => _MenuScreenState();
}

class _MenuScreenState extends ConsumerState<MenuScreen> {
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
            subtitle: context.tr(LocaleKeys.menuSubtitle),
            action: FilledButton.icon(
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
          ),
          Expanded(
            child: ProductGrid(
              products: products,
              onTap: _edit,
              canTapSoldOut: true,
            ),
          ),
        ],
      );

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
