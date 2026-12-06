import 'package:flutter/material.dart';

/// Dessine l'anneau du cadran des 60 prochains jours. Les échéances viendront s'y poser, avec le
/// haut de l'anneau pour aujourd'hui (voir `wheelFraction`).
class WheelPainter extends CustomPainter {
  const WheelPainter({required this.track, this.strokeWidth = 14});

  /// Couleur de l'anneau.
  final Color track;

  /// Épaisseur de l'anneau.
  final double strokeWidth;

  @override
  void paint(Canvas pCanvas, Size pSize) {
    final vPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = track;
    final vRadius = (pSize.shortestSide - strokeWidth) / 2;
    pCanvas.drawCircle(pSize.center(Offset.zero), vRadius, vPaint);
  }

  @override
  bool shouldRepaint(WheelPainter pOld) => pOld.track != track || pOld.strokeWidth != strokeWidth;
}
