import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/statement_guard.dart';

void main() {
  test('un petit texte passe', () {
    final vBytes = Uint8List.fromList('date;libellé;montant\n01/02/2026;x;1,00\n'.codeUnits);
    expect(checkStatementFile(vBytes, pIsPdf: false), FileVerdict.ok);
  });

  test('un texte trop gros est refusé, un PDF de la même taille passe', () {
    final vBig = Uint8List(maxStatementTextBytes + 1)..fillRange(0, maxStatementTextBytes + 1, 65);
    expect(checkStatementFile(vBig, pIsPdf: false), FileVerdict.tooBig);
    expect(checkStatementFile(vBig, pIsPdf: true), FileVerdict.ok);
  });

  test('un fichier énorme est refusé même en PDF', () {
    final vHuge = Uint8List(maxStatementBytes + 1);
    expect(checkStatementFile(vHuge, pIsPdf: true), FileVerdict.tooBig);
  });

  test('un fichier binaire n\'est pas du texte', () {
    final vBinary = Uint8List.fromList(List.generate(500, (pAt) => pAt % 3 == 0 ? 0 : 200));
    expect(checkStatementFile(vBinary, pIsPdf: false), FileVerdict.notText);
  });

  test('un fichier vide reste permis', () {
    expect(checkStatementFile(Uint8List(0), pIsPdf: false), FileVerdict.ok);
  });

  test('un texte sans dates n\'est pas un relevé', () {
    expect(looksUnlikeStatement('Salaire brut 3 000,00\nNet à payer 2 400,00\nCongés 25'), isTrue);
    expect(looksUnlikeStatement(''), isTrue);
  });

  test('un texte avec beaucoup de lignes à date est un relevé', () {
    const vText = '01/02/2026 CARTE 12,00\n02/02/2026 VIREMENT 30,00\nSolde';
    expect(looksUnlikeStatement(vText), isFalse);
  });

  test('un PDF se reconnaît à son début', () {
    expect(isPdfBytes(Uint8List.fromList('%PDF-1.7 ...'.codeUnits)), isTrue);
    expect(isPdfBytes(Uint8List.fromList('date;libellé'.codeUnits)), isFalse);
    expect(isPdfBytes(Uint8List(2)), isFalse);
  });
}
