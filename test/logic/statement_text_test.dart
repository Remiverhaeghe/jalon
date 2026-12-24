import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/statement_text.dart';

void main() {
  test('l\'en-tête d\'un PDF est reconnu, pas un texte ordinaire', () {
    expect(isPdfBytes([0x25, 0x50, 0x44, 0x46, 0x2d]), isTrue);
    expect(isPdfBytes('Date;Libellé'.codeUnits), isFalse);
    expect(isPdfBytes(const [0x25, 0x50]), isFalse);
  });

  test('un CSV simple est lu, un texte sans opération donne une liste vide', () {
    final vRead = statementFromText('Date;Libellé;Montant\n05/12/2026;PAIN;-3,50\n', pIsPdf: false);

    expect(vRead?.lines.single.cents, -350);
    expect(statementFromText('rien', pIsPdf: false)?.lines, isEmpty);
  });
}
