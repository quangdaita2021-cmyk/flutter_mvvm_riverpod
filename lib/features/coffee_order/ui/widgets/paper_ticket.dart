import 'package:flutter/material.dart';

import '../../../../extensions/build_context_extension.dart';

/// Paper torn off a roll: a toothed lower edge, and an upper one too when
/// [isTornOnTop].
class PaperTicket extends StatelessWidget {
  const PaperTicket({super.key, required this.child, this.isTornOnTop = false});

  final Widget child;
  final bool isTornOnTop;

  @override
  Widget build(BuildContext context) {
    return PhysicalShape(
      clipper: _TornEdgeClipper(isTornOnTop: isTornOnTop),
      color: context.secondaryWidgetColor,
      elevation: 1,
      child: Padding(
        padding: EdgeInsets.only(
          top: isTornOnTop ? _TornEdgeClipper.toothHeight : 0,
          bottom: _TornEdgeClipper.toothHeight,
        ),
        child: child,
      ),
    );
  }
}

class _TornEdgeClipper extends CustomClipper<Path> {
  const _TornEdgeClipper({required this.isTornOnTop});

  static const toothHeight = 8.0;
  static const _toothWidth = 12.0;

  final bool isTornOnTop;

  @override
  Path getClip(Size size) {
    final count = (size.width / _toothWidth).round().clamp(1, 1000);
    final half = size.width / count / 2;
    final path = Path()..moveTo(0, isTornOnTop ? toothHeight : 0);
    if (isTornOnTop) {
      for (var i = 0; i < count; i++) {
        path
          ..lineTo((2 * i + 1) * half, 0)
          ..lineTo((2 * i + 2) * half, toothHeight);
      }
    } else {
      path.lineTo(size.width, 0);
    }
    path.lineTo(size.width, size.height - toothHeight);
    for (var i = count - 1; i >= 0; i--) {
      path
        ..lineTo((2 * i + 1) * half, size.height)
        ..lineTo(2 * i * half, size.height - toothHeight);
    }
    return path..close();
  }

  @override
  bool shouldReclip(_TornEdgeClipper oldClipper) =>
      isTornOnTop != oldClipper.isTornOnTop;
}

/// The line to cut or fold along.
class DashedLine extends StatelessWidget {
  const DashedLine({super.key});

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: const Size(double.infinity, 1),
        painter: _DashedLinePainter(context.secondaryTextColor),
      );
}

class _DashedLinePainter extends CustomPainter {
  const _DashedLinePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, 0), Offset(x + 4, 0), paint);
    }
  }

  @override
  bool shouldRepaint(_DashedLinePainter oldDelegate) =>
      color != oldDelegate.color;
}
