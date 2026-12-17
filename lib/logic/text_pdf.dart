import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:syncfusion_flutter_pdf/pdf.dart';

import 'pdf_borne.dart';
import 'savs_pdf.dart' show pdfSafe;

const _margin = 40.0;
const _pageWidth = 595.0;
const _pageHeight = 842.0;
const _bottom = _pageHeight - 50;
const _wrapAt = 92;

/// Coupe [pText] en lignes d'au plus [pWidth] caractères, sur les espaces.
List<String> wrapText(String pText, {int pWidth = _wrapAt}) {
  final rLines = <String>[];
  var vLine = '';
  for (final vWord in pText.split(' ')) {
    if (vLine.isEmpty) {
      vLine = vWord;
    } else if (vLine.length + 1 + vWord.length <= pWidth) {
      vLine = '$vLine $vWord';
    } else {
      rLines.add(vLine);
      vLine = vWord;
    }
  }
  rLines.add(vLine);

  return rLines;
}

/// Saut de page dans les lignes de [buildTextPdf].
const pdfPageBreak = '\f';

/// Écrit un PDF de texte : un titre, puis des lignes ; une ligne qui commence par « # » est un
/// intertitre, une ligne vide laisse un blanc, [pdfPageBreak] passe à la page suivante. Les lignes
/// trop longues passent à la ligne.
Future<Uint8List> buildTextPdf(String pTitle, List<String> pLines) async {
  final vDocument = PdfDocument();
  final vFont = PdfStandardFont(PdfFontFamily.helvetica, 10);
  final vBold = PdfStandardFont(PdfFontFamily.helvetica, 12, style: PdfFontStyle.bold);
  final vTitle = PdfStandardFont(PdfFontFamily.helvetica, 16, style: PdfFontStyle.bold);
  var vPage = vDocument.pages.add();
  var vY = _margin;

  void write(String pText, PdfFont pFont, double pHeight) {
    if (vY + pHeight > _bottom) {
      vPage = vDocument.pages.add();
      vY = _margin;
    }
    vPage.graphics.drawString(
      pdfSafe(pText),
      pFont,
      brush: PdfBrushes.black,
      bounds: Rect.fromLTWH(_margin, vY, _pageWidth - 2 * _margin, pHeight),
    );
    vY += pHeight;
  }

  // En-tête : la borne de Jalon à gauche du titre
  drawPdfBorne(vPage.graphics, _margin - 6, vY - 6, 32);
  vPage.graphics.drawString(
    pdfSafe(pTitle),
    vTitle,
    brush: PdfBrushes.black,
    bounds: Rect.fromLTWH(_margin + 34, vY, _pageWidth - 2 * _margin - 34, 28),
  );
  vY += 28;
  for (final vLine in pLines) {
    if (vLine == pdfPageBreak) {
      vPage = vDocument.pages.add();
      vY = _margin;
    } else if (vLine.isEmpty) {
      vY += 8;
    } else if (vLine.startsWith('# ')) {
      vY += 6;
      write(vLine.substring(2), vBold, 18);
    } else {
      for (final vPart in wrapText(vLine)) {
        write(vPart, vFont, 14);
      }
    }
  }

  final vBytes = Uint8List.fromList(await vDocument.save());
  vDocument.dispose();

  return vBytes;
}
