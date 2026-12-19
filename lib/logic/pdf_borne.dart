import 'dart:ui' show Offset, Rect;

import 'package:syncfusion_flutter_pdf/pdf.dart';

/// Arcs de la roue en degrés depuis le haut : or, turquoise, bleu (voir `wheelArcs` de BorneMark).
const _arcs = [(0.0, 137.5), (145.0, 237.0), (244.5, 301.8)];

/// Dessine la roue de Jalon dans un PDF : même dessin que l'icône (`tool/dessiner_icone.py`) et que
/// `BorneMark`, dans le carré de côté [pSide] dont le coin haut gauche est ([pLeft], [pTop]).
void drawPdfBorne(PdfGraphics pGraphics, double pLeft, double pTop, double pSide) {
  final vScale = pSide / 100;
  Offset p(double pX, double pY) => Offset(pLeft + pX * vScale, pTop + pY * vScale);
  final vRing = Rect.fromPoints(p(18, 22), p(82, 86));
  PdfPen pen(PdfColor pColor) => PdfPen(pColor, width: 11 * vScale);

  pGraphics.drawArc(vRing, 0, 360, pen: pen(PdfColor(34, 52, 79)));
  final vColors = [PdfColor(224, 178, 74), PdfColor(68, 194, 178), PdfColor(142, 184, 255)];
  for (var vIndex = 0; vIndex < _arcs.length; vIndex++) {
    final (vFrom, vTo) = _arcs[vIndex];
    pGraphics.drawArc(vRing, vFrom - 90, vTo - vFrom, pen: pen(vColors[vIndex]));
  }
  pGraphics.drawPath(
    PdfPath()..addPolygon([p(50, 10), p(56, 21), p(44, 21)]),
    brush: PdfSolidBrush(PdfColor(234, 240, 247)),
  );
}
