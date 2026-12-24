import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/paper_envelope.dart';

void main() {
  test('l\'enveloppe garde le nom du fichier et son contenu en base 64', () {
    final vBytes = Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x00, 0xFF]);
    final vJson = jsonDecode(paperEnvelopeJson('a-1.pdf', vBytes)) as Map<String, Object?>;
    final vPaper = vJson['papier']! as Map<String, Object?>;

    expect(vPaper['nom'], 'a-1.pdf');
    expect(base64Decode(vPaper['donnees']! as String), vBytes);
  });
}
