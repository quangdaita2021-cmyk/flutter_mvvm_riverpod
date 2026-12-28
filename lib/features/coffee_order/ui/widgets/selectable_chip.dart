import 'package:flutter/material.dart';

import '../../../../extensions/build_context_extension.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_theme.dart';
import '../../../common/ui/widgets/material_ink_well.dart';

class SelectableChip extends StatelessWidget {
  const SelectableChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: isSelected,
      child: Ink(
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.blueberry100
              : context.secondaryWidgetColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isSelected ? AppColors.blueberry100 : context.dividerColor,
          ),
        ),
        child: MaterialInkWell(
          radius: 24,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              label,
              style: AppTheme.title14.copyWith(
                color: isSelected ? AppColors.mono0 : context.primaryTextColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
