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
    this.isOnWall = false,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  /// For the tiled wall of a header, which is dark in both themes.
  final bool isOnWall;

  @override
  Widget build(BuildContext context) {
    final selectedColor = isOnWall || context.isDarkMode
        ? AppColors.turmeric100
        : AppColors.jade100;
    final onSelectedColor =
        isOnWall || context.isDarkMode ? AppColors.roast100 : AppColors.mono0;
    return Semantics(
      selected: isSelected,
      child: Ink(
        decoration: BoxDecoration(
          color: isSelected
              ? selectedColor
              : isOnWall
                  ? AppColors.jade110
                  : context.secondaryWidgetColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? selectedColor
                : isOnWall
                    ? AppColors.jade80
                    : context.dividerColor,
          ),
        ),
        child: MaterialInkWell(
          radius: 8,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              label,
              style: AppTheme.subtitle14.copyWith(
                color: isSelected
                    ? onSelectedColor
                    : isOnWall
                        ? AppColors.mono0
                        : context.primaryTextColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
