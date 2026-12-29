import 'package:flutter/material.dart';

import '../../../../theme/app_colors.dart';
import '../../../../theme/app_theme.dart';

/// The main action of a screen, shown in its header.
class HeaderButton extends StatelessWidget {
  const HeaderButton({
    super.key,
    required this.iconData,
    required this.label,
    required this.onPressed,
  });

  final IconData iconData;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.turmeric100,
        foregroundColor: AppColors.roast100,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        padding: const EdgeInsets.all(16),
      ),
      onPressed: onPressed,
      icon: Icon(iconData),
      label: Text(label, style: AppTheme.title14),
    );
  }
}
