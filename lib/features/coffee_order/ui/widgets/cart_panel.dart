import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../extensions/build_context_extension.dart';
import '../../../../extensions/currency_extension.dart';
import '../../../../generated/locale_keys.g.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_theme.dart';
import '../../../common/ui/widgets/primary_button.dart';
import '../../../common/ui/widgets/secondary_button.dart';
import '../../model/coffee_order.dart';
import '../../model/order_line.dart';
import 'empty_message.dart';
import 'order_label.dart';
import 'quantity_stepper.dart';
import 'total_row.dart';

class CartPanel extends StatelessWidget {
  const CartPanel({
    super.key,
    required this.order,
    required this.onQuantityChanged,
    required this.onSendToBar,
    required this.onPay,
  });

  final CoffeeOrder? order;
  final void Function(OrderLine line, int quantity) onQuantityChanged;
  final VoidCallback onSendToBar;
  final VoidCallback onPay;

  @override
  Widget build(BuildContext context) {
    final order = this.order;
    if (order == null) {
      return EmptyMessage(
        iconData: Icons.receipt_long,
        text: context.tr(LocaleKeys.cartEmpty),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${context.tr(LocaleKeys.cart)} ${order.code}',
          style: AppTheme.title18.copyWith(color: context.primaryTextColor),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 16),
            itemCount: order.lines.length,
            separatorBuilder: (context, _) =>
                Divider(height: 16, color: context.dividerColor),
            itemBuilder: (_, index) => _CartLine(
              line: order.lines[index],
              onQuantityChanged: (quantity) =>
                  onQuantityChanged(order.lines[index], quantity),
            ),
          ),
        ),
        TotalRow(
          label: context.tr(LocaleKeys.total),
          amount: order.total,
          isEmphasized: true,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: SecondaryButton(
                text: context.tr(LocaleKeys.sendToBar),
                isEnable: order.hasDraft,
                onPressed: onSendToBar,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: PrimaryButton(
                text: context.tr(LocaleKeys.pay),
                onPressed: onPay,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CartLine extends StatelessWidget {
  const _CartLine({required this.line, required this.onQuantityChanged});

  final OrderLine line;
  final ValueChanged<int> onQuantityChanged;

  @override
  Widget build(BuildContext context) {
    final options = line.options;
    final detailStyle =
        AppTheme.body12.copyWith(color: context.secondaryTextColor);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                line.isDraft
                    ? line.product.name
                    : '${line.quantity} × ${line.product.name}',
                style: AppTheme.title14.copyWith(
                  color: context.primaryTextColor,
                ),
              ),
              if (options != null)
                Text(context.optionsLabel(options), style: detailStyle),
              if (line.note.isNotEmpty) Text(line.note, style: detailStyle),
              Text(
                line.total.toVnd(),
                style: AppTheme.title14.copyWith(
                  color: context.primaryTextColor,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        if (line.isDraft)
          QuantityStepper(
            quantity: line.quantity,
            onChanged: onQuantityChanged,
          )
        else
          _StatusLabel(isPreparing: line.isPreparing),
      ],
    );
  }
}

class _StatusLabel extends StatelessWidget {
  const _StatusLabel({required this.isPreparing});

  final bool isPreparing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isPreparing ? AppColors.cempedak40 : AppColors.watermelon20,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        context.tr(
          isPreparing ? LocaleKeys.linePreparing : LocaleKeys.lineDone,
        ),
        style: AppTheme.title12.copyWith(color: AppColors.mono100),
      ),
    );
  }
}
