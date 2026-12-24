import 'dart:typed_data';

import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../logic/activity_log.dart';
import '../logic/layout_text.dart';
import '../logic/text_quality.dart';

/// Extrait le texte d'un PDF en gardant sa mise en page (une ligne par ligne du document, les
/// colonnes séparées par des espaces) ; lève une exception quand le PDF est illisible ou protégé.
typedef PdfTextReader = String Function(Uint8List pBytes);

String readPdfText(Uint8List pBytes) {
  try {
    final vText = _readPdfText(pBytes);
    if (looksGarbled(vText)) {
      // Polices sans table de correspondance : le texte livré est cassé. Vide, il laisse la
      // reconnaissance de texte lire les pages dessinées.
      noteActivity('lecture', 'Texte du PDF illisible (caractères cassés) : lecture des pages');

      return '';
    }

    return vText;
  } on TypeError catch (pError, pStack) {
    // Une structure de PDF que l'extracteur ne sait pas lire : pas de texte, la lecture par
    // reconnaissance des pages prend le relais. Les trois premières lignes de la pile disent où.
    noteActivity(
      'lecture',
      'Extraction du texte impossible (${pError.runtimeType}) : '
          '${pStack.toString().split('\n').take(3).map((pLine) => pLine.trim()).join(' | ')}',
    );

    return '';
  }
}

String _readPdfText(Uint8List pBytes) {
  final vDocument = PdfDocument(inputBytes: pBytes);
  try {
    final vExtractor = PdfTextExtractor(vDocument);
    var vLayout = '';
    try {
      vLayout = vExtractor.extractText(layoutText: true);
    } on TypeError catch (pError, pStack) {
      // L'extraction en mise en page plante sur certains PDF (relevés CIC) : on repart des mots et
      // de leurs positions, qui se lisent encore.
      noteActivity(
        'lecture',
        'Mise en page impossible (${pError.runtimeType}) : '
            '${pStack.toString().split('\n').take(2).map((pLine) => pLine.trim()).join(' | ')}',
      );
    }
    if (vLayout.trim().isNotEmpty && !looksSpaceless(vLayout)) {
      return vLayout;
    }
    // Mots collés, texte vide ou extraction tombée : on relit ligne par ligne, mot par mot
    noteActivity(
      'lecture',
      'PDF relu mot à mot (${vLayout.trim().isEmpty ? 'texte vide' : 'mots collés'})',
    );
    final vWords = <PositionedWord>[];
    for (final vLine in vExtractor.extractTextLines()) {
      for (final vWord in vLine.wordCollection) {
        final vBounds = vWord.bounds;
        vWords.add(
          PositionedWord(
            text: vWord.text,
            left: vBounds.left,
            right: vBounds.right,
            top: vBounds.top,
            bottom: vBounds.bottom,
          ),
        );
      }
    }
    final vRebuilt = layoutFromWords(vWords);

    return vRebuilt.trim().isEmpty ? vLayout : vRebuilt;
  } finally {
    vDocument.dispose();
  }
}
