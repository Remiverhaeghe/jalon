import 'dart:typed_data';
import 'dart:ui' show Offset;

import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../logic/activity_log.dart';
import '../logic/pdf_split.dart';

/// Pages lues au plus pour couper un PDF général : au-delà, le PDF reste entier.
const splitMaxPages = 80;

/// Lit les pages [pPages] (comptées depuis 0) d'un PDF sans texte ; rend le texte par rang de page.
typedef PdfPagesOcr = Future<Map<int, String>> Function(Uint8List pPdf, List<int> pPages);

/// Coupe un PDF général (un scan de plusieurs papiers à la suite) en un PDF par papier. Le texte de
/// chaque page vient du PDF, ou de la lecture [pOcr] quand la page n'a pas de texte. Un PDF d'une
/// page, trop long, illisible ou qui forme un seul papier est rendu tel quel.
Future<List<Uint8List>> splitGeneralPdf(Uint8List pBytes, {required PdfPagesOcr pOcr}) async {
  PdfDocument? vSource;
  try {
    vSource = PdfDocument(inputBytes: pBytes);
    final vCount = vSource.pages.count;
    if (vCount < 2 || vCount > splitMaxPages) {
      return [pBytes];
    }
    final vExtractor = PdfTextExtractor(vSource);
    final vTexts = <String>[for (var vAt = 0; vAt < vCount; vAt++) _pageText(vExtractor, vAt)];
    final vEmpty = [
      for (var vAt = 0; vAt < vCount; vAt++)
        if (vTexts[vAt].trim().isEmpty) vAt,
    ];
    if (vEmpty.isNotEmpty) {
      final vRead = await pOcr(pBytes, vEmpty);
      for (final vEntry in vRead.entries) {
        vTexts[vEntry.key] = vEntry.value;
      }
    }
    final vRuns = splitPages(vTexts);
    if (vRuns.length < 2) {
      return [pBytes];
    }
    noteActivity('lecture', 'PDF général coupé : $vCount pages en ${vRuns.length} papiers');

    return [for (final vRun in vRuns) await _extract(vSource, vRun)];
  } on Object catch (pError) {
    // Un PDF que l'extracteur ne sait pas lire reste entier : rien n'est perdu
    noteActivity(
      'lecture',
      'PDF général non coupé : ${pError.runtimeType}',
      pLevel: LogLevel.warning,
    );

    return [pBytes];
  } finally {
    vSource?.dispose();
  }
}

String _pageText(PdfTextExtractor pExtractor, int pAt) {
  try {
    return pExtractor.extractText(startPageIndex: pAt, endPageIndex: pAt);
  } on TypeError {
    return '';
  }
}

Future<Uint8List> _extract(PdfDocument pSource, PageRun pRun) async {
  final vOut = PdfDocument();
  vOut.pageSettings.margins.all = 0;
  for (var vAt = pRun.first; vAt <= pRun.last; vAt++) {
    final vPage = pSource.pages[vAt];
    vOut.pageSettings.size = vPage.size;
    vOut.pages.add().graphics.drawPdfTemplate(vPage.createTemplate(), Offset.zero);
  }
  final vBytes = Uint8List.fromList(await vOut.save());
  vOut.dispose();

  return vBytes;
}
