import 'dart:ui' show Offset, Rect;

import 'package:syncfusion_flutter_pdf/pdf.dart';

/// Dessine la borne de Jalon dans un PDF : même dessin que l'icône (`tool/dessiner_icone.py`) et que
/// `BorneMark`, dans le carré de côté [pSide] dont le coin haut gauche est ([pLeft], [pTop]).
void drawPdfBorne(PdfGraphics pGraphics, double pLeft, double pTop, double pSide) {
  final vScale = pSide / 100;
  Offset p(double pX, double pY) => Offset(pLeft + pX * vScale, pTop + pY * vScale);
  Rect box(double pL, double pT, double pR, double pB) =>
      Rect.fromPoints(p(pL, pT), p(pR, pB));

  final vStone = PdfSolidBrush(PdfColor(234, 240, 247));
  final vCap = PdfSolidBrush(PdfColor(224, 178, 74));
  final vBase = PdfSolidBrush(PdfColor(68, 194, 178));
  final vLetter = PdfPen(PdfColor(15, 27, 45), width: 7 * vScale)..lineCap = PdfLineCap.round;
  // Corps : rectangle sous le dôme ; chapeau : dôme et bande jusqu'à 50
  pGraphics.drawRectangle(brush: vStone, bounds: box(30, 50, 70, 84));
  pGraphics.drawPie(box(30, 24, 70, 64), 180, 180, brush: vCap);
  pGraphics.drawRectangle(brush: vCap, bounds: box(30, 44, 70, 50));
  // « J » : jambage puis crochet
  pGraphics.drawLine(vLetter, p(57, 55), p(57, 69));
  pGraphics.drawArc(box(43, 62, 57, 76), 0, 180, pen: vLetter);
  pGraphics.drawRectangle(brush: vBase, bounds: box(22, 84, 78, 89));
}
