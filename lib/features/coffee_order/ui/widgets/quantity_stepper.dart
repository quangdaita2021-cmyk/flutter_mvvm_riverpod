import 'package:flutter/material.dart';

import '../../../../extensions/build_context_extension.dart';
import '../../../../theme/app_theme.dart';

class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.quantity,
    required this.onChanged,
    this.min = 0,
  });

  final int quantity;
  final int min;
  final ValueChanged<int> onChanged;

  static final _buttonStyle = IconButton.styleFrom(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
  );

  @override
  Widget build(BuildContext context) {
    final willRemove = quantity == 1 && min == 0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.outlined(
          style: _buttonStyle,
          onPressed: quantity > min ? () => onChanged(quantity - 1) : null,
          icon: Icon(willRemove ? Icons.delete_outline : Icons.remove),
        ),
        SizedBox(
          width: 32,
          child: Text(
            '$quantity',
            textAlign: TextAlign.center,
            style: AppTheme.title20.copyWith(color: context.primaryTextColor),
          ),
        ),
        IconButton.outlined(
          style: _buttonStyle,
          onPressed: () => onChanged(quantity + 1),
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}
