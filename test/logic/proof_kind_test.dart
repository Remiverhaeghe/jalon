import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/proof_kind.dart';

Uint8List _bytes(List<int> pHead) => Uint8List.fromList([...pHead, 0, 0, 0, 0, 0, 0]);

void main() {
  test('un PDF, un JPEG et un PNG se reconnaissent à leurs premiers octets', () {
    expect(proofExtensionOf(_bytes([0x25, 0x50, 0x44, 0x46])), 'pdf');
    expect(proofExtensionOf(_bytes([0xFF, 0xD8, 0xFF, 0xE0])), 'jpg');
    expect(proofExtensionOf(_bytes([0x89, 0x50, 0x4E, 0x47, 0x0D])), 'png');
  });

  test('tout autre fichier, ou un fichier trop court, est écarté', () {
    expect(proofExtensionOf(_bytes([0x50, 0x4B, 0x03, 0x04])), isNull);
    expect(proofExtensionOf(Uint8List.fromList([0x25, 0x50])), isNull);
    expect(proofExtensionOf(Uint8List(0)), isNull);
  });
}
