import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Plus grand côté gardé : au-delà, la lecture ralentit sans gagner en netteté.
const _maxSide = 2600;

/// Prépare une photo de papier pour la lecture : redressée selon son orientation, réduite, en
/// niveaux de gris et au contraste étiré ; [pQuarterTurns] la tourne de quarts de tour, pour un papier
/// photographié de travers. Écrit une copie à côté de [pPath] et rend son adresse ;
/// null quand l'image ne se décode pas. Tout se passe sur le téléphone ; l'appelant supprime la
/// copie après lecture.
Future<String?> enhancePhoto(String pPath, {int pQuarterTurns = 0}) async {
  try {
    final vBytes = await File(pPath).readAsBytes();
    final vOut = await compute(_enhanceBytes, (vBytes, pQuarterTurns));
    if (vOut == null) {
      return null;
    }
    final vFile = File('$pPath.clair$pQuarterTurns.jpg');
    await vFile.writeAsBytes(vOut, flush: true);

    return vFile.path;
  } on Object {
    return null;
  }
}

Uint8List? _enhanceBytes((Uint8List, int) pArgs) {
  var vImage = img.decodeImage(pArgs.$1);
  if (vImage == null) {
    return null;
  }
  vImage = img.bakeOrientation(vImage);
  if (pArgs.$2 % 4 != 0) {
    vImage = img.copyRotate(vImage, angle: 90.0 * (pArgs.$2 % 4));
  }
  if (math.max(vImage.width, vImage.height) > _maxSide) {
    vImage = vImage.width >= vImage.height
        ? img.copyResize(vImage, width: _maxSide)
        : img.copyResize(vImage, height: _maxSide);
  }
  vImage = img.grayscale(vImage);
  vImage = img.normalize(vImage, min: 0, max: 255);

  return Uint8List.fromList(img.encodeJpg(vImage, quality: 92));
}
