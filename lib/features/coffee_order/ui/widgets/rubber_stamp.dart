import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';

/// A word stamped at an angle, such as "sold out" or "paid".
class RubberStamp extends StatelessWidget {
  const RubberStamp({
    super.key,
    required this.text,
    required this.color,
    this.backgroundColor,
  });

  final String text;
  final Color color;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -pi / 24,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: backgroundColor,
          border: Border.all(color: color, width: 2),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(text, style: AppTheme.price20.copyWith(color: color)),
      ),
    );
  }
}
