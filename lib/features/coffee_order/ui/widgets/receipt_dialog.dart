import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../extensions/build_context_extension.dart';
import '../../../../extensions/currency_extension.dart';
import '../../../../extensions/date_time_extension.dart';
import '../../../../generated/locale_keys.g.dart';
import '../../../../theme/app_theme.dart';
import '../../../common/ui/widgets/primary_button.dart';
import '../../model/coffee_order.dart';
import '../../model/order_line.dart';
import 'order_label.dart';
import 'paper_ticket.dart';
import 'rubber_stamp.dart';
import 'total_row.dart';

/// Receipt of a paid order.
class ReceiptDialog extends StatelessWidget {
  const ReceiptDialog({super.key, required this.order});

  final CoffeeOrder order;

  @override
  Widget build(BuildContext context) {
    final paidAt = order.paidAt!;
    final method = order.paymentMethod!;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: PaperTicket(
          isTornOnTop: true,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                Text(
                  context.tr(LocaleKeys.receipt),
                  style: AppTheme.title32.copyWith(
                    color: context.primaryTextColor,
                  ),
                ),
                Text(
                  '${context.orderLabel(order)}\n'
                  '${paidAt.toHHmm()} ${paidAt.toddMMYYYY()}',
                  textAlign: TextAlign.center,
                  style: AppTheme.body14.copyWith(
                    color: context.secondaryTextColor,
                  ),
                ),
                const DashedLine(),
                for (final line in order.lines) _ReceiptLine(line: line),
                const DashedLine(),
                TotalRow(
                  label: context.tr(LocaleKeys.total),
                  amount: order.total,
                  isEmphasized: true,
                ),
                TotalRow(
                  label: context.tr(method.labelKey),
                  amount: order.cashReceived ?? order.total,
                ),
                if (order.change > 0)
                  TotalRow(
                    label: context.tr(LocaleKeys.change),
                    amount: order.change,
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: RubberStamp(
                    text: context.tr(LocaleKeys.paidStamp),
                    color: context.alertTextColor,
                  ),
                ),
                Text(
                  context.tr(LocaleKeys.receiptThanks),
                  style: AppTheme.body14.copyWith(
                    color: context.secondaryTextColor,
                  ),
                ),
                PrimaryButton(
                  text: context.tr(LocaleKeys.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReceiptLine extends StatelessWidget {
  const _ReceiptLine({required this.line});

  final OrderLine line;

  @override
  Widget build(BuildContext context) {
    final options = line.options;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${line.quantity} × ${line.product.name}',
                style: AppTheme.body14.copyWith(
                  color: context.primaryTextColor,
                ),
              ),
              if (options != null)
                Text(
                  context.optionsLabel(options),
                  style: AppTheme.body12.copyWith(
                    color: context.secondaryTextColor,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          line.total.toVnd(),
          style: AppTheme.price16.copyWith(color: context.primaryTextColor),
        ),
      ],
    );
  }
}
