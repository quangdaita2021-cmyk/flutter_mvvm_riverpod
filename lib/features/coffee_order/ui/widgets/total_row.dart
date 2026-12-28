import 'package:flutter/material.dart';

import '../../../../extensions/build_context_extension.dart';
import '../../../../extensions/currency_extension.dart';
import '../../../../theme/app_theme.dart';

class TotalRow extends StatelessWidget {
  const TotalRow({
    super.key,
    required this.label,
    required this.amount,
    this.isEmphasized = false,
  });

  final String label;
  final int amount;
  final bool isEmphasized;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTheme.body14.copyWith(color: context.secondaryTextColor),
          ),
        ),
        Text(
          amount.toVnd(),
          style: (isEmphasized ? AppTheme.title20 : AppTheme.title14)
              .copyWith(color: context.primaryTextColor),
        ),
      ],
    );
  }
}
