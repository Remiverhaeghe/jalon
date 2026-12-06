import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../logic/wheel.dart';
import 'family_shape.dart';
import 'theme.dart';

/// Dessine le cadran des 60 prochains jours : l'anneau, et les échéances posées dessus avec le
/// haut pour aujourd'hui (voir `wheelDots`).
class WheelPainter extends CustomPainter {
  const WheelPainter({required this.colors, this.dots = const [], this.strokeWidth = 14});

  final JalonColors colors;
  final List<WheelDot> dots;
  final double strokeWidth;

  @override
  void paint(Canvas pCanvas, Size pSize) {
    final vCenter = pSize.center(Offset.zero);
    final vRadius = (pSize.shortestSide - strokeWidth) / 2;
    final vRing = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = colors.track;
    pCanvas.drawCircle(vCenter, vRadius, vRing);
    for (final vDot in dots) {
      final vAngle = vDot.fraction * 2 * math.pi - math.pi / 2;
      final vDistance = vRadius - vDot.layer * 20;
      drawFamilyShape(
        pCanvas,
        vDot.family,
        vCenter + Offset(math.cos(vAngle), math.sin(vAngle)) * vDistance,
        pFill: familyColor(colors, vDot.family),
        pEdge: colors.ground,
      );
    }
  }

  @override
  bool shouldRepaint(WheelPainter pOld) =>
      pOld.colors != colors || pOld.strokeWidth != strokeWidth || !listEquals(pOld.dots, dots);
}
