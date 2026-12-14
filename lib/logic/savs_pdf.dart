import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:syncfusion_flutter_pdf/pdf.dart';

import 'savs_form.dart';

const _margin = 40.0;
const _pageWidth = 595.0;
const _pageHeight = 842.0;
const _bottom = _pageHeight - 50;

/// Le texte d'un PDF standard ne sait écrire que le latin de base : le reste devient « ? ».
String pdfSafe(String pText) =>
    String.fromCharCodes([for (final vUnit in pText.runes) vUnit < 256 ? vUnit : 63]);

/// Écrit le dossier en PDF à champs remplissables : une ligne de saisie par champ de texte, une
/// case par choix. Les réponses déjà données [pAnswers] sont placées dans les champs ; rien d'autre
/// n'y figure.
Future<Uint8List> buildSavsPdf(Map<String, String> pAnswers, {FormSpec? pSpec}) async {
  final vSpec = pSpec ?? savsSpec;
  final vDocument = PdfDocument();
  final vFont = PdfStandardFont(PdfFontFamily.helvetica, 10);
  final vBold = PdfStandardFont(PdfFontFamily.helvetica, 12, style: PdfFontStyle.bold);
  final vTitle = PdfStandardFont(PdfFontFamily.helvetica, 16, style: PdfFontStyle.bold);
  var vPage = vDocument.pages.add();
  var vY = _margin;

  void ensure(double pHeight) {
    if (vY + pHeight > _bottom) {
      vPage = vDocument.pages.add();
      vY = _margin;
    }
  }

  void write(String pText, PdfFont pFont, {double pX = _margin, double pHeight = 14}) {
    vPage.graphics.drawString(
      pdfSafe(pText),
      pFont,
      brush: PdfBrushes.black,
      bounds: Rect.fromLTWH(pX, vY, _pageWidth - pX - _margin, pHeight),
    );
  }

  void box(String pName, Rect pBounds, String pText, {bool pMulti = false}) {
    vDocument.form.fields.add(
      PdfTextBoxField(
        vPage,
        pName,
        pBounds,
        text: pdfSafe(pText),
        font: vFont,
        multiline: pMulti,
        borderColor: PdfColor(120, 120, 120),
      ),
    );
  }

  write(vSpec.title, vTitle, pHeight: 24);
  vY += 30;

  for (final vSection in vSpec.sections) {
    ensure(60);
    write(vSection.title, vBold, pHeight: 18);
    vY += 20;
    for (final vField in vSection.fields) {
      final vAnswer = pAnswers[vField.id] ?? '';
      switch (vField.kind) {
        case SavsKind.text:
        case SavsKind.date:
          ensure(36);
          write(vField.label, vFont);
          vY += 13;
          box(vField.id, Rect.fromLTWH(_margin, vY, _pageWidth - 2 * _margin, 18), vAnswer);
          vY += 26;
        case SavsKind.multiline:
          ensure(80);
          write(vField.label, vFont);
          vY += 13;
          box(
            vField.id,
            Rect.fromLTWH(_margin, vY, _pageWidth - 2 * _margin, 52),
            vAnswer,
            pMulti: true,
          );
          vY += 60;
        case SavsKind.choice:
        case SavsKind.multi:
          final vChosen = vField.kind == SavsKind.multi ? selectedOptions(vAnswer) : {vAnswer};
          ensure(30 + 16.0 * vField.options.length);
          write(vField.label, vFont);
          vY += 14;
          for (var vIndex = 0; vIndex < vField.options.length; vIndex++) {
            final vOption = vField.options[vIndex];
            final vCheck = PdfCheckBoxField(
              vPage,
              '${vField.id}.$vIndex',
              Rect.fromLTWH(_margin + 8, vY, 10, 10),
              borderColor: PdfColor(120, 120, 120),
            );
            vCheck.isChecked = vChosen.contains(vOption);
            vDocument.form.fields.add(vCheck);
            write(vOption, vFont, pX: _margin + 24);
            vY += 16;
          }
          vY += 6;
      }
    }
    vY += 10;
  }

  final vBytes = Uint8List.fromList(await vDocument.save());
  vDocument.dispose();

  return vBytes;
}
