import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../extensions/build_context_extension.dart';
import '../../../generated/locale_keys.g.dart';
import '../../../theme/app_colors.dart';
import '../../common/ui/widgets/common_dialog.dart';
import '../model/coffee_order.dart';
import '../model/order_line.dart';
import '../model/product.dart';
import '../repository/menu_repository.dart';
import 'view_model/coffee_order_view_model.dart';
import 'view_model/menu_view_model.dart';
import 'view_model/owner_view_model.dart';
import 'widgets/cart_bar.dart';
import 'widgets/cart_panel.dart';
import 'widgets/order_label.dart';
import 'widgets/payment_sheet.dart';
import 'widgets/product_grid.dart';
import 'widgets/product_options_sheet.dart';
import 'widgets/receipt_dialog.dart';
import 'widgets/screen_header.dart';
import 'widgets/surface_card.dart';

/// Takes the order of a table, or a takeaway order when [tableNumber] is null.
class OrderScreen extends ConsumerStatefulWidget {
  const OrderScreen({
    super.key,
    this.orderId,
    this.tableNumber,
    this.tableName,
  });

  final String? orderId;
  final int? tableNumber;
  final String? tableName;

  @override
  ConsumerState createState() => _OrderScreenState();
}

class _OrderScreenState extends ConsumerState<OrderScreen> {
  static const _wideLayoutWidth = 800.0;

  late String? _orderId = widget.orderId;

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
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ProductGrid(
                    header: (categories) => ScreenHeader(
                      title: context.placeLabel(
                        widget.tableNumber,
                        widget.tableName,
                      ),
                      leading: HeaderIconButton(
                        iconData: Icons.arrow_back,
                        tooltip:
                            MaterialLocalizations.of(context).backButtonTooltip,
                        onPressed: context.pop,
                      ),
                      action: order == null || !ref.watch(isOwnerProvider)
                          ? null
                          : HeaderIconButton(
                              iconData: Icons.delete_outline,
                              tooltip: context.tr(LocaleKeys.cancelOrder),
                              onPressed: () => _confirmCancel(order),
                            ),
                      bottom: categories,
                    ),
                    products: ref.watch(menuViewModelProvider).value ?? [],
                    onTap: _addProduct,
                  ),
                ),
                if (isWide)
                  SizedBox(
                    width: 360,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(0, 16, 16, 16),
                      child: SurfaceCard(child: _buildCart(order)),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: isWide || order == null
          ? null
          : CartBar(
              itemCount: order.itemCount,
              total: order.total,
              onTap: _showCart,
            ),
    );
  }

  Widget _buildCart(CoffeeOrder? order) => CartPanel(
        order: order,
        onQuantityChanged: (line, quantity) =>
            _viewModel.changeQuantity(order!.id, line.id, quantity),
        onSendToBar: () => _sendToBar(order!),
        onPay: () => _pay(order!),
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
      tableName: widget.tableName,
    );
    if (mounted && orderId != null) setState(() => _orderId = orderId);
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
    final isSent = await _viewModel.sendToBar(order.id);
    if (mounted && isSent) context.pop();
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

    final isPaid = await _viewModel.pay(
      order.id,
      method: payment.method,
      cashReceived: payment.cashReceived,
    );
    final paidOrder =
        ref.read(coffeeOrderViewModelProvider).value?.orderById(order.id);
    if (!mounted || !isPaid || paidOrder == null) return;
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
