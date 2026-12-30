import 'package:flutter/material.dart';

import '../logic/salary_trend.dart';

/// La courbe du salaire : une ligne avec une aire douce dessous, le dernier point marqué, et en
/// pointillé orange le minimum de la convention au même taux d'activité quand il est connu.
class SalaryTrendChart extends StatelessWidget {
  const SalaryTrendChart({super.key, required this.points, this.minimumCents, this.height = 56});

  final List<SalaryPoint> points;
  final int? minimumCents;
  final double height;

  @override
  Widget build(BuildContext pContext) {
    if (points.length < 2) {
      return const SizedBox.shrink();
    }
    final vColor = Theme.of(pContext).colorScheme.primary;

    return Semantics(
      container: true,
      child: SizedBox(
        key: const Key('salary-trend'),
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: _TrendPainter(points: points, color: vColor, minimumCents: minimumCents),
        ),
      ),
    );
  }
}

class _TrendPainter extends CustomPainter {
  const _TrendPainter({required this.points, required this.color, this.minimumCents});

  final List<SalaryPoint> points;
  final int? minimumCents;
  final Color color;

  @override
  void paint(Canvas pCanvas, Size pSize) {
    final vCents = [for (final vPoint in points) vPoint.cents];
    final vAll = [...vCents, ?minimumCents];
    final vMin = vAll.reduce((pA, pB) => pA < pB ? pA : pB);
    final vMax = vAll.reduce((pA, pB) => pA > pB ? pA : pB);
    final vSpan = (vMax - vMin) == 0 ? 1 : (vMax - vMin);
    const vPad = 6.0;
    Offset at(int pIndex) => Offset(
      vPad + (pSize.width - 2 * vPad) * pIndex / (points.length - 1),
      pSize.height - vPad - (pSize.height - 2 * vPad) * (vCents[pIndex] - vMin) / vSpan,
    );
    final vFloor = minimumCents;
    if (vFloor != null) {
      final vY = pSize.height - vPad - (pSize.height - 2 * vPad) * (vFloor - vMin) / vSpan;
      final vDash = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.orange;
      for (var vX = vPad; vX < pSize.width - vPad; vX += 8) {
        pCanvas.drawLine(Offset(vX, vY), Offset(vX + 4, vY), vDash);
      }
    }
    final vLine = Path()..moveTo(at(0).dx, at(0).dy);
    for (var vIndex = 1; vIndex < points.length; vIndex++) {
      vLine.lineTo(at(vIndex).dx, at(vIndex).dy);
    }
    final vArea = Path.from(vLine)
      ..lineTo(at(points.length - 1).dx, pSize.height)
      ..lineTo(at(0).dx, pSize.height)
      ..close();
    pCanvas.drawPath(vArea, Paint()..color = color.withValues(alpha: 0.12));
    pCanvas.drawPath(
      vLine,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
    pCanvas.drawCircle(at(points.length - 1), 4.5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_TrendPainter pOld) =>
      pOld.points != points || pOld.color != color || pOld.minimumCents != minimumCents;
}
