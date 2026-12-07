import 'package:flutter/material.dart';

import '../logic/due.dart';
import 'theme.dart';

/// Couleur d'une famille.
Color familyColor(JalonColors pColors, DueFamily pFamily) => switch (pFamily) {
  DueFamily.subscription => pColors.subscription,
  DueFamily.upkeep => pColors.upkeep,
  DueFamily.warranty => pColors.warranty,
};

/// Dessine la forme d'une famille : rond pour un abonnement, losange pour un entretien, carré pour
/// une garantie. La couleur ne porte jamais seule le sens.
void drawFamilyShape(
  Canvas pCanvas,
  DueFamily pFamily,
  Offset pCenter, {
  required Color pFill,
  required Color pEdge,
  double pRadius = 8,
}) {
  final vFill = Paint()..color = pFill;
  final vEdge = Paint()
    ..color = pEdge
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2;
  switch (pFamily) {
    case DueFamily.subscription:
      pCanvas.drawCircle(pCenter, pRadius, vFill);
      pCanvas.drawCircle(pCenter, pRadius, vEdge);
    case DueFamily.upkeep:
      final vReach = pRadius * 1.25;
      final vPath = Path()
        ..moveTo(pCenter.dx, pCenter.dy - vReach)
        ..lineTo(pCenter.dx + vReach, pCenter.dy)
        ..lineTo(pCenter.dx, pCenter.dy + vReach)
        ..lineTo(pCenter.dx - vReach, pCenter.dy)
        ..close();
      pCanvas.drawPath(vPath, vFill);
      pCanvas.drawPath(vPath, vEdge);
    case DueFamily.warranty:
      final vRect = Rect.fromCenter(center: pCenter, width: pRadius * 1.75, height: pRadius * 1.75);
      pCanvas.drawRect(vRect, vFill);
      pCanvas.drawRect(vRect, vEdge);
  }
}

/// Petite marque d'une famille, à côté de son nom dans une liste. Cachée aux lecteurs d'écran : le
/// nom de la famille est écrit à côté.
class FamilyMark extends StatelessWidget {
  const FamilyMark({super.key, required this.family, this.size = 24});

  final DueFamily family;
  final double size;

  @override
  Widget build(BuildContext pContext) {
    final vColors = JalonColors.of(pContext);

    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _MarkPainter(family, familyColor(vColors, family), vColors.ground),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.family, this.fill, this.edge);

  final DueFamily family;
  final Color fill;
  final Color edge;

  @override
  void paint(Canvas pCanvas, Size pSize) {
    drawFamilyShape(
      pCanvas,
      family,
      pSize.center(Offset.zero),
      pFill: fill,
      pEdge: edge,
      pRadius: pSize.width * 0.34,
    );
  }

  @override
  bool shouldRepaint(_MarkPainter pOld) =>
      pOld.family != family || pOld.fill != fill || pOld.edge != edge;
}
