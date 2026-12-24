import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/layout_text.dart';
import 'package:jalon/logic/statement_pdf.dart';

PositionedWord _word(String pText, double pLeft, double pTop, {double pChar = 4.4}) =>
    PositionedWord(
      text: pText,
      left: pLeft,
      right: pLeft + pText.length * pChar,
      top: pTop,
      bottom: pTop + 8,
    );

void main() {
  test('des mots sans position ne donnent rien', () {
    expect(layoutFromWords(const []), '');
    expect(layoutFromWords([_word(' ', 10, 10)]), '');
  });

  test('la largeur d\'un caractère se déduit des mots, 4,5 à défaut', () {
    expect(characterWidth([_word('ab', 0, 0)]), 4.5);
    expect(characterWidth([_word('abcdef', 0, 0, pChar: 5)]), closeTo(5, 0.001));
  });

  test('les mots d\'une même hauteur forment une ligne, les lignes se lisent de haut en bas', () {
    final vText = layoutFromWords([
      _word('Opération', 100, 40.5),
      _word('Date', 10, 40),
      _word('suite', 10, 60),
    ]);

    expect(vText.split('\n').first, startsWith('  Date'));
    expect(vText.split('\n').first, endsWith('Opération'));
    expect(vText.split('\n')[1].trim(), 'suite');
  });

  test('deux mots proches restent séparés par une espace au moins', () {
    final vText = layoutFromWords([_word('PAIEMENT', 10, 10), _word('CB', 10.5, 10)]);

    expect(vText.trim(), 'PAIEMENT CB');
  });

  test('un relevé à colonnes retrouve ses débits et ses crédits', () {
    final vWords = [
      _word('Date', 20, 10),
      _word('valeur', 70, 10),
      _word('Opération', 130, 10),
      _word('Débit', 380, 10),
      _word('EUROS', 410, 10),
      _word('Crédit', 460, 10),
      _word('EUROS', 490, 10),
      _word('07/10/2024', 20, 30),
      _word('07/10/2024', 70, 30),
      _word('PAIEMENT', 130, 30),
      _word('CB', 175, 30),
      _word('HAZEBROUCK', 195, 30),
      _word('12,50', 420, 30),
      _word('08/10/2024', 20, 50),
      _word('08/10/2024', 70, 50),
      _word('VIREMENT', 130, 50),
      _word('SALAIRE', 175, 50),
      _word('1.500,00', 480, 50),
    ];
    final vText = layoutFromWords(vWords);

    expect(isLayoutStatement(vText), isTrue);
    final vImport = parseLayoutStatement(vText);
    expect(vImport.lines, hasLength(2));
    expect(vImport.lines[0].cents, -1250);
    expect(vImport.lines[1].cents, 150000);
  });
}
