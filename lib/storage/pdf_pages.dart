import 'dart:typed_data';

import 'package:pdfx/pdfx.dart';

/// Dessine les premières pages d'un PDF en images PNG, pour les faire lire par la reconnaissance de
/// texte quand le PDF n'a pas de texte (un scan). Tout se passe sur le téléphone.
typedef PdfPageRasterizer = Future<List<Uint8List>> Function(Uint8List pPdf, {int pMaxPages});

/// Pages lues au plus : un contrat ou un relevé scanné tient en quelques pages, et la lecture de
/// chaque page prend du temps.
const ocrMaxPages = 4;

/// Pages affichées au plus dans la visionneuse.
const viewerMaxPages = 30;

/// Largeur des images, en pixels : assez fine pour lire un texte courant, assez légère pour la
/// mémoire.
const _targetWidth = 1600.0;

/// Rasterisation par le moteur PDF d'Android (pdfx) ; une page qui ne se dessine pas est ignorée.
Future<List<Uint8List>> rasterizeSystemPdf(Uint8List pPdf, {int pMaxPages = ocrMaxPages}) async {
  final rPages = <Uint8List>[];
  final vDocument = await PdfDocument.openData(pPdf);
  try {
    final vCount = vDocument.pagesCount < pMaxPages ? vDocument.pagesCount : pMaxPages;
    for (var vAt = 1; vAt <= vCount; vAt++) {
      final vPage = await vDocument.getPage(vAt);
      try {
        final vScale = _targetWidth / vPage.width;
        final vImage = await vPage.render(
          width: vPage.width * vScale,
          height: vPage.height * vScale,
          format: PdfPageImageFormat.png,
          backgroundColor: '#FFFFFF',
        );
        if (vImage != null) {
          rPages.add(vImage.bytes);
        }
      } finally {
        await vPage.close();
      }
    }
  } finally {
    await vDocument.close();
  }

  return rPages;
}
