import 'dart:io';

import 'package:flutter/services.dart' show PlatformException;
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../logic/activity_log.dart';
import '../logic/photo_quality.dart';
import 'photo_enhance.dart';

/// Lit le texte d'une photo rangée à l'adresse [pPath] ; null quand rien n'est lisible.
typedef TextRecognizerFn = Future<String?> Function(String pPath);

Future<String?> _read(String pPath) async {
  final vRecognizer = TextRecognizer();
  try {
    final vResult = await vRecognizer.processImage(InputImage.fromFilePath(pPath));

    return vResult.text.trim().isEmpty ? null : vResult.text;
  } on Object catch (pError) {
    // Format que ML Kit ne lit pas : la relecture sur image éclaircie retentera. Le type et le
    // code de la panne (jamais le texte de l'image) disent si le modèle manque ou si l'image est
    // refusée.
    final vCode = pError is PlatformException ? ' (code ${pError.code})' : '';
    noteActivity(
      'lecture',
      'reconnaissance de texte en échec : ${pError.runtimeType}$vCode',
      pLevel: LogLevel.warning,
    );

    return null;
  } finally {
    await vRecognizer.close();
  }
}

/// Reconnaissance de texte de ML Kit (alphabet latin), faite sur le téléphone : le modèle est
/// embarqué dans l'appli, aucune image ne part sur Internet. Quand la première lecture est maigre,
/// la photo est redressée, mise en niveaux de gris et contrastée, puis relue : la plus fournie des
/// deux lectures est gardée.
Future<String?> recognizeSystemText(String pPath) async {
  final vFirst = await _read(pPath);
  if (!needsEnhancement(vFirst)) {
    return vFirst;
  }
  var rBest = vFirst;
  // Un papier photographié de travers ne se lit qu'une fois tourné : on essaie les quatre sens,
  // dans l'ordre, et on s'arrête dès que la lecture est assez fournie.
  for (var vTurns = 0; vTurns < 4 && needsEnhancement(rBest); vTurns++) {
    final vClear = await enhancePhoto(pPath, pQuarterTurns: vTurns);
    if (vClear == null) {
      break;
    }
    try {
      rBest = betterReading(rBest, await _read(vClear));
    } finally {
      try {
        await File(vClear).delete();
      } on Object {
        // La copie est temporaire : un échec de suppression ne change pas la lecture.
      }
    }
  }

  return rBest;
}
