import 'dart:typed_data';
import 'dart:ui' show Rect, Size;

import 'package:image/image.dart' as img;
import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../logic/activity_log.dart';
import '../logic/pdf_compress.dart';
import 'pdf_pages.dart';

/// Largeur d'une page allégée, en points PDF (A4).
const _pageWidth = 595.0;

/// Allège un PDF scanné : chaque page est dessinée, recompressée en JPEG puis réunie dans un
/// nouveau PDF. Rend [pPdf] tel quel quand il a du texte, qu'il est déjà léger, trop long, illisible
/// ou que le gain est trop faible. Rien du contenu n'est journalisé : seulement les tailles.
Future<Uint8List> compressScannedPdf(
  Uint8List pPdf, {
  required PdfPageRasterizer pRasterize,
  required bool pHasText,
  int pQuality = 70,
}) async {
  PdfDocument? vSource;
  PdfDocument? vOut;
  try {
    vSource = PdfDocument(inputBytes: pPdf);
    final vPages = vSource.pages.count;
    vSource.dispose();
    vSource = null;
    if (!worthCompressing(pBytes: pPdf.length, pPages: vPages, pHasText: pHasText)) {
      return pPdf;
    }
    final vImages = await pRasterize(pPdf, pMaxPages: compressMaxPages);
    if (vImages.length != vPages) {
      return pPdf;
    }
    vOut = PdfDocument();
    vOut.pageSettings.margins.all = 0;
    for (final vPng in vImages) {
      final vDecoded = img.decodeImage(vPng);
      if (vDecoded == null) {
        return pPdf;
      }
      final vHeight = _pageWidth * vDecoded.height / vDecoded.width;
      vOut.pageSettings.size = Size(_pageWidth, vHeight);
      final vJpeg = img.encodeJpg(vDecoded, quality: pQuality);
      vOut.pages.add().graphics.drawImage(
        PdfBitmap(vJpeg),
        Rect.fromLTWH(0, 0, _pageWidth, vHeight),
      );
    }
    final vLight = Uint8List.fromList(await vOut.save());
    if (!keepCompressed(pPdf.length, vLight.length)) {
      noteActivity('photos', 'PDF scanné non allégé : ${pPdf.length} → ${vLight.length} octets');

      return pPdf;
    }
    noteActivity('photos', 'PDF scanné allégé : ${pPdf.length} → ${vLight.length} octets');

    return vLight;
  } on Object catch (pError) {
    noteActivity(
      'photos',
      'PDF scanné non allégé : ${pError.runtimeType}',
      pLevel: LogLevel.warning,
    );

    return pPdf;
  } finally {
    vSource?.dispose();
    vOut?.dispose();
  }
}
