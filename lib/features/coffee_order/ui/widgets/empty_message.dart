import 'package:flutter/material.dart';

import '../../../../extensions/build_context_extension.dart';
import '../../../../theme/app_theme.dart';
import 'phin_glass.dart';

class EmptyMessage extends StatelessWidget {
  const EmptyMessage({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const PhinGlass(level: 0.2, height: 120),
            const SizedBox(height: 24),
            Text(
              text,
              textAlign: TextAlign.center,
              style: AppTheme.body14.copyWith(
                color: context.secondaryTextColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
