import 'package:flutter/material.dart';

import '../../../../extensions/build_context_extension.dart';
import '../../../common/ui/widgets/material_ink_well.dart';

class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    super.key,
    required this.child,
    this.color,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
  });

  final Widget child;
  final Color? color;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color ?? context.secondaryWidgetColor,
      borderRadius: BorderRadius.circular(16),
      child: MaterialInkWell(
        radius: 16,
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
