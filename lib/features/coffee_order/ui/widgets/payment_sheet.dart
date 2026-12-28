import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../extensions/build_context_extension.dart';
import '../../../../extensions/currency_extension.dart';
import '../../../../generated/locale_keys.g.dart';
import '../../../../theme/app_theme.dart';
import '../../../common/ui/widgets/primary_button.dart';
import '../../model/coffee_order.dart';
import 'selectable_chip.dart';
import 'total_row.dart';

typedef Payment = ({PaymentMethod method, int? cashReceived});

/// Amounts a customer is likely to hand over for [total]: the total rounded up
/// to the usual banknotes.
List<int> suggestCashAmounts(int total) => {
      for (final note in const [10000, 50000, 100000, 200000, 500000])
        (total / note).ceil() * note,
    }.where((amount) => amount > total).toList()
      ..sort();

/// Pops with the [Payment], or null when dismissed.
class PaymentSheet extends StatefulWidget {
  const PaymentSheet({super.key, required this.total});

  final int total;

  @override
  State<PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends State<PaymentSheet> {
  PaymentMethod _method = PaymentMethod.cash;
  late int _cashReceived = widget.total;

  @override
  Widget build(BuildContext context) {
    final isCash = _method == PaymentMethod.cash;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        24,
        16,
        MediaQuery.paddingOf(context).bottom + 16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          TotalRow(
            label: context.tr(LocaleKeys.total),
            amount: widget.total,
            isEmphasized: true,
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final method in PaymentMethod.values)
                SelectableChip(
                  label: context.tr(method.labelKey),
                  isSelected: method == _method,
                  onTap: () => setState(() => _method = method),
                ),
            ],
          ),
          if (isCash) ...[
            Text(
              context.tr(LocaleKeys.cashReceived),
              style: AppTheme.subtitle14.copyWith(
                color: context.secondaryTextColor,
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final amount in [
                  widget.total,
                  ...suggestCashAmounts(widget.total),
                ])
                  SelectableChip(
                    label: amount == widget.total
                        ? context.tr(LocaleKeys.cashExact)
                        : amount.toVnd(),
                    isSelected: amount == _cashReceived,
                    onTap: () => setState(() => _cashReceived = amount),
                  ),
              ],
            ),
            TotalRow(
              label: context.tr(LocaleKeys.change),
              amount: _cashReceived - widget.total,
            ),
          ],
          PrimaryButton(
            text: context.tr(LocaleKeys.confirmPayment),
            onPressed: () => Navigator.pop<Payment>(
              context,
              (method: _method, cashReceived: isCash ? _cashReceived : null),
            ),
          ),
        ],
      ),
    );
  }
}
