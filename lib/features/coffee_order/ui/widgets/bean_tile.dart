import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../theme/app_colors.dart';

/// The shop's cement floor tile: four coffee beans in the middle, and rings in
/// the corners that become cup rims where tiles meet.
class BeanTilePainter extends CustomPainter {
  const BeanTilePainter({
    required this.ground,
    required this.motif,
    this.ringCenter,
    this.tileSize,
    this.hasBeans = true,
  });

  final Color ground;
  final Color motif;

  /// What is in the cups; [motif] when null.
  final Color? ringCenter;

  /// Repeats tiles of this size; one tile fills everything when null.
  final double? tileSize;

  /// False leaves the middle free for text.
  final bool hasBeans;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..clipRect(Offset.zero & size)
      ..drawRect(Offset.zero & size, Paint()..color = ground);
    final side = tileSize ?? size.shortestSide;
    for (var y = 0.0; y < size.height; y += side) {
      for (var x = 0.0; x < size.width; x += side) {
        _paintTile(
          canvas,
          tileSize == null
              ? Offset.zero & size
              : Rect.fromLTWH(x, y, side, side),
        );
      }
      if (tileSize == null) break;
    }
  }

  void _paintTile(Canvas canvas, Rect tile) {
    final unit = tile.shortestSide / 100;
    final motifPaint = Paint()..color = motif;
    final groundPaint = Paint()..color = ground;
    final centerPaint = Paint()..color = ringCenter ?? motif;
    canvas
      ..save()
      ..clipRect(tile);
    for (final corner in [
      tile.topLeft,
      tile.topRight,
      tile.bottomLeft,
      tile.bottomRight,
    ]) {
      canvas
        ..drawCircle(corner, 27 * unit, motifPaint)
        ..drawCircle(corner, 19 * unit, groundPaint)
        ..drawCircle(corner, 11 * unit, centerPaint);
    }
    if (hasBeans) {
      for (var quarter = 0; quarter < 4; quarter++) {
        canvas
          ..save()
          ..translate(tile.center.dx, tile.center.dy)
          ..rotate(quarter * pi / 2)
          ..translate(0, -21 * unit);
        paintBean(canvas, 17 * unit, bean: motif, crease: ground);
        canvas.restore();
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(BeanTilePainter oldDelegate) =>
      ground != oldDelegate.ground ||
      motif != oldDelegate.motif ||
      ringCenter != oldDelegate.ringCenter ||
      tileSize != oldDelegate.tileSize ||
      hasBeans != oldDelegate.hasBeans;
}

/// Paints an upright coffee bean around the origin.
void paintBean(
  Canvas canvas,
  double radius, {
  required Color bean,
  required Color crease,
}) {
  canvas
    ..drawOval(
      Rect.fromCenter(
        center: Offset.zero,
        width: radius * 1.06,
        height: radius * 2,
      ),
      Paint()..color = bean,
    )
    ..drawPath(
      Path()
        ..moveTo(0, -radius)
        ..cubicTo(
          radius * 0.42,
          -radius * 0.35,
          -radius * 0.42,
          radius * 0.35,
          0,
          radius,
        ),
      Paint()
        ..color = crease
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius * 0.18,
    );
}

/// A tiled wall in the shop's green, behind headers and the sign-in.
class TileWall extends StatelessWidget {
  const TileWall({super.key, required this.child, this.tileSize = 64});

  final Widget child;
  final double tileSize;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: BeanTilePainter(
          ground: AppColors.jade100,
          motif: AppColors.jade110,
          tileSize: tileSize,
        ),
        // Buttons draw their colors on the nearest material, which would
        // otherwise be behind the wall.
        child: Material(type: MaterialType.transparency, child: child),
      ),
    );
  }
}
