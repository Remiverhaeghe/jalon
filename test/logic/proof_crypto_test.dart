import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/proof_crypto.dart';

void main() {
  final vKey = List.generate(32, (pIndex) => pIndex);
  final vPlain = List.generate(300, (pIndex) => pIndex % 251);

  test('une pièce chiffrée se relit avec la même clé', () async {
    final vSealed = await sealBytes(vPlain, vKey, pRandom: Random(1));

    expect(isSealedBytes(vSealed), isTrue);
    expect(vSealed, isNot(vPlain));
    expect(await openBytes(vSealed, vKey), vPlain);
  });

  test('deux chiffrements du même contenu diffèrent (nonce neuf)', () async {
    final vA = await sealBytes(vPlain, vKey);
    final vB = await sealBytes(vPlain, vKey);

    expect(vA, isNot(vB));
  });

  test('mauvaise clé ou fichier abîmé : rien n\'est rendu', () async {
    final vSealed = await sealBytes(vPlain, vKey);
    final vDamaged = List<int>.of(vSealed)..[30] ^= 1;

    expect(await openBytes(vSealed, List.generate(32, (pIndex) => 7)), isNull);
    expect(await openBytes(vDamaged, vKey), isNull);
  });

  test('un fichier en clair n\'est pas pris pour un fichier chiffré', () async {
    expect(isSealedBytes([1, 2, 3]), isFalse);
    expect(isSealedBytes(List.filled(60, 0)), isFalse);
    expect(await openBytes(List.filled(60, 0), vKey), isNull);
  });
}
