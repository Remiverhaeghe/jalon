import 'dart:typed_data';

import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../logic/activity_log.dart';
import '../logic/text_quality.dart';

/// Extrait le texte d'un PDF en gardant sa mise en page (une ligne par ligne du document, les
/// colonnes séparées par des espaces) ; lève une exception quand le PDF est illisible ou protégé.
typedef PdfTextReader = String Function(Uint8List pBytes);

String readPdfText(Uint8List pBytes) {
  final vDocument = PdfDocument(inputBytes: pBytes);
  try {
    final vExtractor = PdfTextExtractor(vDocument);
    final vLayout = vExtractor.extractText(layoutText: true);
    if (vLayout.trim().isNotEmpty && !looksSpaceless(vLayout)) {
      return vLayout;
    }
    // Mots collés ou texte vide : on relit ligne par ligne, mot par mot
    noteActivity(
      'lecture',
      'PDF relu mot à mot (${vLayout.trim().isEmpty ? 'texte vide' : 'mots collés'})',
    );
    final vLines = vExtractor.extractTextLines().map(
      (pLine) => pLine.wordCollection.map((pWord) => pWord.text).join(' '),
    );
    final vWords = vLines.join('\n');

    return vWords.trim().isEmpty ? vLayout : vWords;
  } finally {
    vDocument.dispose();
  }
}
