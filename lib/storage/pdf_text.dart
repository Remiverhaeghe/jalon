import 'dart:typed_data';

import 'package:syncfusion_flutter_pdf/pdf.dart';

/// Extrait le texte d'un PDF en gardant sa mise en page (une ligne par ligne du document, les
/// colonnes séparées par des espaces) ; lève une exception quand le PDF est illisible ou protégé.
typedef PdfTextReader = String Function(Uint8List pBytes);

String readPdfText(Uint8List pBytes) {
  final vDocument = PdfDocument(inputBytes: pBytes);
  try {
    return PdfTextExtractor(vDocument).extractText(layoutText: true);
  } finally {
    vDocument.dispose();
  }
}
