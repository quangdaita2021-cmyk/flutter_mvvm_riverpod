import 'package:flutter/material.dart';

import '../../../../extensions/build_context_extension.dart';
import '../../../../theme/app_colors.dart';

/// A glass filling with coffee, [level] going from 0 to 1, under its drip
/// filter when [hasPhin].
class PhinGlass extends StatelessWidget {
  const PhinGlass({
    super.key,
    required this.level,
    this.hasPhin = true,
    this.height = 64,
    this.coffeeColor,
  });

  final double level;
  final bool hasPhin;
  final double height;
  final Color? coffeeColor;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(height * (hasPhin ? 0.68 : 0.8), height),
      painter: _PhinGlassPainter(
        level: level.clamp(0, 1),
        hasPhin: hasPhin,
        outline: context.primaryTextColor,
        metal: context.dividerColor,
        coffee: coffeeColor ??
            (context.isDarkMode ? AppColors.turmeric110 : AppColors.roast80),
      ),
    );
  }
}

/// Draws the filter in the upper 46 of 100 units of height, the glass below.
class _PhinGlassPainter extends CustomPainter {
  const _PhinGlassPainter({
    required this.level,
    required this.hasPhin,
    required this.outline,
    required this.metal,
    required this.coffee,
  });

  final double level;
  final bool hasPhin;
  final Color outline;
  final Color metal;
  final Color coffee;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.height / (hasPhin ? 100 : 60);
    canvas
      ..translate(size.width / 2, hasPhin ? 0 : -42 * unit)
      ..scale(unit);
    final line = Paint()
      ..color = outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    const top = 46.0;
    const bottom = 98.0;
    final glass = Path()
      ..moveTo(-21, top)
      ..lineTo(-16, bottom)
      ..lineTo(16, bottom)
      ..lineTo(21, top);
    // Never quite full, as nobody could carry it.
    final surface = bottom - (bottom - top - 8) * level;
    canvas
      ..save()
      ..clipPath(glass)
      ..drawRect(
        Rect.fromLTRB(-24, surface, 24, bottom),
        Paint()..color = coffee,
      )
      ..restore();
    if (hasPhin) {
      if (level < 1) {
        canvas.drawLine(
          const Offset(0, top),
          Offset(0, surface),
          Paint()
            ..color = coffee
            ..strokeWidth = 2,
        );
      }
      final body = RRect.fromLTRBAndCorners(
        -17,
        14,
        17,
        42,
        bottomLeft: const Radius.circular(4),
        bottomRight: const Radius.circular(4),
      );
      canvas
        ..drawRRect(body, Paint()..color = metal)
        ..drawRRect(body, line)
        ..drawLine(const Offset(-20, 14), const Offset(20, 14), line)
        ..drawLine(const Offset(0, 14), const Offset(0, 7), line)
        ..drawCircle(const Offset(0, 5), 2.6, line)
        ..drawLine(const Offset(-30, 43), const Offset(30, 43), line);
    }
    canvas.drawPath(glass, line);
  }

  @override
  bool shouldRepaint(_PhinGlassPainter oldDelegate) =>
      level != oldDelegate.level ||
      hasPhin != oldDelegate.hasPhin ||
      outline != oldDelegate.outline ||
      metal != oldDelegate.metal ||
      coffee != oldDelegate.coffee;
}

/// A glass being filled over and over, while something loads.
class PhinLoading extends StatefulWidget {
  const PhinLoading({super.key});

  @override
  State<PhinLoading> createState() => _PhinLoadingState();
}

class _PhinLoadingState extends State<PhinLoading>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, __) => PhinGlass(level: _controller.value, height: 96),
      ),
    );
  }
}
