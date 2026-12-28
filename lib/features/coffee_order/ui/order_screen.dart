import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../extensions/build_context_extension.dart';
import '../../../extensions/currency_extension.dart';
import '../../../generated/locale_keys.g.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_theme.dart';
import '../../common/ui/widgets/common_dialog.dart';
import '../../common/ui/widgets/common_header.dart';
import '../model/coffee_order.dart';
import '../model/order_line.dart';
import '../model/product.dart';
import '../repository/menu_repository.dart';
import 'view_model/coffee_order_view_model.dart';
import 'widgets/cart_panel.dart';
import 'widgets/order_label.dart';
import 'widgets/payment_sheet.dart';
import 'widgets/product_card.dart';
import 'widgets/product_options_sheet.dart';
import 'widgets/receipt_dialog.dart';
import 'widgets/selectable_chip.dart';
import 'widgets/surface_card.dart';

/// Takes the order of a table, or a takeaway order when [tableNumber] is null.
class OrderScreen extends ConsumerStatefulWidget {
  const OrderScreen({super.key, this.orderId, this.tableNumber});

  final String? orderId;
  final int? tableNumber;

  @override
  ConsumerState createState() => _OrderScreenState();
}

class _OrderScreenState extends ConsumerState<OrderScreen> {
  static const _wideLayoutWidth = 800.0;

  late String? _orderId = widget.orderId;
  ProductCategory? _category;

  CoffeeOrderViewModel get _viewModel =>
      ref.read(coffeeOrderViewModelProvider.notifier);

  @override
  Widget build(BuildContext context) {
    final savedOrder = ref.watch(
      coffeeOrderViewModelProvider
          .select((it) => it.value?.orderById(_orderId)),
    );
    final order = savedOrder?.isOpen == true ? savedOrder : null;
    final isWide = MediaQuery.sizeOf(context).width >= _wideLayoutWidth;

    return Scaffold(
      backgroundColor: context.secondaryBackgroundColor,
      body: Column(
        children: [
          CommonHeader(
            header: context.placeLabel(widget.tableNumber),
            action: order == null
                ? null
                : IconButton(
                    tooltip: context.tr(LocaleKeys.cancelOrder),
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _confirmCancel(order),
                  ),
          ),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _buildMenu()),
                if (isWide)
                  SizedBox(
                    width: 360,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(0, 0, 16, 16),
                      child: SurfaceCard(child: _buildCart(order)),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar:
          isWide || order == null ? null : _buildCartBar(order),
    );
  }

  Widget _buildMenu() {
    final products = ref
        .watch(menuRepositoryProvider)
        .getProducts()
        .where((it) => _category == null || it.category == _category)
        .toList();
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            spacing: 8,
            children: [
              for (final category in [null, ...ProductCategory.values])
                SelectableChip(
                  label: context.tr(
                    category?.labelKey ?? LocaleKeys.categoryAll,
                  ),
                  isSelected: category == _category,
                  onTap: () => setState(() => _category = category),
                ),
            ],
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 200,
              mainAxisExtent: 176,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
            ),
            itemCount: products.length,
            itemBuilder: (context, index) => ProductCard(
              product: products[index],
              onTap: () => _addProduct(products[index]),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCart(CoffeeOrder? order) => CartPanel(
        order: order,
        onQuantityChanged: (line, quantity) =>
            _viewModel.changeQuantity(order!.id, line.id, quantity),
        onSendToBar: () => _sendToBar(order!),
        onPay: () => _pay(order!),
      );

  Widget _buildCartBar(CoffeeOrder order) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SurfaceCard(
            color: AppColors.blueberry100,
            onTap: _showCart,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${context.tr(
                      LocaleKeys.itemCount,
                      args: ['${order.itemCount}'],
                    )} • ${order.total.toVnd()}',
                    style: AppTheme.title16.copyWith(color: AppColors.mono0),
                  ),
                ),
                Text(
                  context.tr(LocaleKeys.viewCart),
                  style: AppTheme.title14.copyWith(color: AppColors.mono0),
                ),
                const Icon(Icons.chevron_right, color: AppColors.mono0),
              ],
            ),
          ),
        ),
      );

  Future<void> _addProduct(Product product) async {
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
    if (line == null) return;

    final orderId = await _viewModel.addLine(
      line,
      orderId: _orderId,
      tableNumber: widget.tableNumber,
    );
    if (mounted) setState(() => _orderId = orderId);
  }

  void _showCart() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.primaryBackgroundColor,
      builder: (sheetContext) => Consumer(
        builder: (_, ref, __) {
          final order = ref.watch(
            coffeeOrderViewModelProvider
                .select((it) => it.value?.orderById(_orderId)),
          );
          return SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.8,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: CartPanel(
                order: order?.isOpen == true ? order : null,
                onQuantityChanged: (line, quantity) =>
                    _viewModel.changeQuantity(order!.id, line.id, quantity),
                onSendToBar: () {
                  Navigator.pop(sheetContext);
                  _sendToBar(order!);
                },
                onPay: () {
                  Navigator.pop(sheetContext);
                  _pay(order!);
                },
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _sendToBar(CoffeeOrder order) async {
    await _viewModel.sendToBar(order.id);
    if (mounted) context.pop();
  }

  Future<void> _pay(CoffeeOrder order) async {
    final payment = await showModalBottomSheet<Payment>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.primaryBackgroundColor,
      builder: (_) => PaymentSheet(total: order.total),
    );
    if (payment == null) return;

    await _viewModel.pay(
      order.id,
      method: payment.method,
      cashReceived: payment.cashReceived,
    );
    final paidOrder =
        ref.read(coffeeOrderViewModelProvider).value?.orderById(order.id);
    if (!mounted || paidOrder == null) return;
    await showDialog<void>(
      context: context,
      builder: (_) => ReceiptDialog(order: paidOrder),
    );
    if (mounted) context.pop();
  }

  void _confirmCancel(CoffeeOrder order) {
    showDialog<void>(
      context: context,
      builder: (_) => CommonDialog(
        title: context.tr(LocaleKeys.cancelOrder),
        content: context.tr(
          LocaleKeys.cancelOrderConfirm,
          args: [order.code],
        ),
        primaryButtonLabel: context.tr(LocaleKeys.cancelOrder),
        primaryButtonBackground: AppColors.rambutan100,
        primaryButtonAction: () => _viewModel.cancel(order.id),
        secondaryButtonLabel: context.tr(LocaleKeys.keepOrder),
      ),
    );
  }
}
