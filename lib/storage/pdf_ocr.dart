import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show PlatformException;

import '../logic/activity_log.dart';
import 'pdf_pages.dart';
import 'text_recognizer.dart';

/// Lit le texte d'un PDF sans texte (un scan) ; null quand rien n'est lisible.
typedef PdfOcrReader = Future<String?> Function(Uint8List pBytes);

/// Pages lues au plus pour un relevé scanné : un relevé de compte dépasse souvent les quatre pages
/// d'un contrat.
const statementOcrMaxPages = 12;

/// Dessine chaque page du PDF, la fait lire par la reconnaissance de texte du téléphone, puis efface
/// l'image : rien ne reste en clair et rien ne part sur Internet.
Future<String?> ocrPdfPages(
  Uint8List pBytes, {
  PdfPageRasterizer pRasterizer = rasterizeSystemPdf,
  TextRecognizerFn pRecognizer = recognizeSystemText,
  int pMaxPages = statementOcrMaxPages,
  Directory? pTemp,
}) async {
  final vSpan = startSpan('lecture', 'lecture d\'un relevé scanné');
  try {
    final vPages = await pRasterizer(pBytes, pMaxPages: pMaxPages);
    final vDir = pTemp ?? Directory.systemTemp;
    final vTexts = <String>[];
    for (final (vAt, vPage) in vPages.indexed) {
      final vFile = File('${vDir.path}/jalon-releve-$vAt-${pBytes.length}.png');
      try {
        await vFile.writeAsBytes(vPage, flush: true);
        final vText = await pRecognizer(vFile.path);
        final vChars = vText?.trim().length ?? 0;
        noteDetail('lecture', 'page ${vAt + 1} : ${vPage.length} octets, $vChars caractères lus');
        if (vText != null && vText.trim().isNotEmpty) {
          vTexts.add(vText.trim());
        }
      } finally {
        if (vFile.existsSync()) {
          await vFile.delete();
        }
      }
    }
    vSpan.end('${vPages.length} page(s) dessinée(s), ${vTexts.length} lue(s)');

    return vTexts.isEmpty ? null : vTexts.join('\n');
  } on Object catch (pError) {
    // Le code et le début du message de la plate-forme disent d'où vient la panne (modèle absent,
    // page non dessinée…) ; ils décrivent le système, jamais le contenu du relevé.
    final vWhere = pError is PlatformException
        ? ' (code ${pError.code}${pError.message == null ? '' : ', ${_cut(pError.message!)}'})'
        : '';
    vSpan.end('relevé scanné illisible : ${pError.runtimeType}$vWhere', pLevel: LogLevel.error);

    return null;
  }
}

String _cut(String pText) {
  final vOne = pText.replaceAll(RegExp(r'\s+'), ' ').trim();

  return vOne.length <= 120 ? vOne : '${vOne.substring(0, 120)}…';
}
