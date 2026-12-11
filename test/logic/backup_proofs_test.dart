import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/backup_proofs.dart';

void main() {
  test('les pièces font l\'aller-retour en base64', () {
    final vProofs = {
      'a-1.jpg': Uint8List.fromList([1, 2, 3]),
      'b-2.pdf': Uint8List.fromList([37, 80, 68, 70]),
    };

    expect(decodeProofs(encodeProofs(vProofs)), vProofs);
  });

  test('une entrée abîmée est ignorée, les autres restent', () {
    final vDecoded = decodeProofs({'bon.jpg': 'AQID', 'mauvais.jpg': '***', 'nombre.jpg': 12});

    expect(vDecoded.keys, ['bon.jpg']);
    expect(vDecoded['bon.jpg'], [1, 2, 3]);
  });

  test('autre chose qu\'une table donne aucune pièce', () {
    expect(decodeProofs(null), isEmpty);
    expect(decodeProofs('texte'), isEmpty);
    expect(decodeProofs(const <Object?>[]), isEmpty);
  });
}
