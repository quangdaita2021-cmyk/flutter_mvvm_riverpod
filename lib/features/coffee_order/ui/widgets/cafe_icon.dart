import 'package:flutter/material.dart';

/// Things from a Vietnamese street coffee shop, drawn for this app.
enum CafeSymbol {
  /// A glass of iced coffee with a straw.
  glass,

  /// The low plastic stool.
  stool,

  /// The drip filter on its glass.
  phin,

  /// The condensed milk can that the money goes into.
  can,
}

class CafeIcon extends StatelessWidget {
  const CafeIcon(
    this.symbol, {
    super.key,
    required this.color,
    this.isFilled = false,
    this.size = 24,
  });

  final CafeSymbol symbol;
  final Color color;
  final bool isFilled;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _CafeIconPainter(symbol, color, isFilled),
    );
  }
}

/// Draws in a 24 × 24 square.
class _CafeIconPainter extends CustomPainter {
  const _CafeIconPainter(this.symbol, this.color, this.isFilled);

  final CafeSymbol symbol;
  final Color color;
  final bool isFilled;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = color;
    switch (symbol) {
      case CafeSymbol.glass:
        _paintGlass(canvas, line, fill);
      case CafeSymbol.stool:
        _paintStool(canvas, line, fill);
      case CafeSymbol.phin:
        _paintPhin(canvas, line, fill);
      case CafeSymbol.can:
        _paintCan(canvas, line, fill);
    }
  }

  void _paintGlass(Canvas canvas, Paint line, Paint fill) {
    canvas
      ..drawPath(
        Path()
          ..moveTo(5, 6)
          ..lineTo(6.6, 22)
          ..lineTo(16.4, 22)
          ..lineTo(18, 6)
          ..close(),
        line,
      )
      ..drawLine(const Offset(12.6, 6), const Offset(14.2, 1.4), line)
      ..drawLine(const Offset(14.2, 1.4), const Offset(18, 1.4), line)
      ..drawPath(
        Path()
          ..moveTo(5.5, 11)
          ..lineTo(6.6, 22)
          ..lineTo(16.4, 22)
          ..lineTo(17.5, 11)
          ..close(),
        isFilled ? fill : line,
      );
  }

  void _paintStool(Canvas canvas, Paint line, Paint fill) {
    final seat = RRect.fromLTRBR(4, 4, 20, 8, const Radius.circular(1.6));
    canvas
      ..drawRRect(seat, isFilled ? fill : line)
      ..drawRRect(seat, line)
      ..drawLine(const Offset(6, 8), const Offset(4, 21), line)
      ..drawLine(const Offset(18, 8), const Offset(20, 21), line)
      ..drawLine(const Offset(5.1, 14), const Offset(18.9, 14), line);
    final apron = Path()
      ..moveTo(6, 8)
      ..lineTo(5.1, 14)
      ..lineTo(18.9, 14)
      ..lineTo(18, 8)
      ..close();
    if (isFilled) canvas.drawPath(apron, fill);
  }

  void _paintPhin(Canvas canvas, Paint line, Paint fill) {
    final body = RRect.fromLTRBR(7, 3.4, 17, 10, const Radius.circular(1));
    canvas
      ..drawRRect(body, isFilled ? fill : line)
      ..drawLine(const Offset(12, 3.4), const Offset(12, 1.2), line)
      ..drawLine(const Offset(3.4, 10.4), const Offset(20.6, 10.4), line)
      ..drawPath(
        Path()
          ..moveTo(7, 10.4)
          ..lineTo(8, 22)
          ..lineTo(16, 22)
          ..lineTo(17, 10.4),
        line,
      )
      ..drawPath(
        Path()
          ..moveTo(7.6, 17)
          ..lineTo(8, 22)
          ..lineTo(16, 22)
          ..lineTo(16.4, 17)
          ..close(),
        isFilled ? fill : line,
      )
      ..drawCircle(const Offset(12, 13.6), 1.1, fill);
  }

  void _paintCan(Canvas canvas, Paint line, Paint fill) {
    canvas
      ..drawPath(
        Path()
          ..moveTo(5, 5)
          ..lineTo(5, 19)
          ..quadraticBezierTo(12, 23.5, 19, 19)
          ..lineTo(19, 5),
        line,
      )
      ..drawOval(const Rect.fromLTRB(5, 2, 19, 8), line)
      ..drawLine(const Offset(10, 5), const Offset(14, 5), line);
    final label = Path()
      ..moveTo(5, 10)
      ..quadraticBezierTo(12, 14.5, 19, 10)
      ..lineTo(19, 16)
      ..quadraticBezierTo(12, 20.5, 5, 16)
      ..close();
    canvas.drawPath(label, isFilled ? fill : line);
  }

  @override
  bool shouldRepaint(_CafeIconPainter oldDelegate) =>
      symbol != oldDelegate.symbol ||
      color != oldDelegate.color ||
      isFilled != oldDelegate.isFilled;
}
