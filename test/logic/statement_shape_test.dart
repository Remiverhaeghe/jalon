import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/statement_shape.dart';

void main() {
  test('une ligne devient sa forme : chiffres en 9, mots en a, espaces gardés', () {
    expect(
      lineShape('12/10/2026 12/10/2026 PAIEMENT CB BOULANGERIE   45,60'),
      '99/99/9999 99/99/9999 a a a   99,99',
    );
    expect(lineShape('FR76 3000 6000 0112 3456 7890 189'), 'a99 9999 9999 9999 9999 9999 999');
    expect(lineShape('IBAN 12345678901234567890'), 'a 9…9');
    expect(lineShape('1 ' * 100).length, 101);
  });

  test('le résumé compte les lignes et garde les formes les plus fréquentes, sans contenu', () {
    final vShape = statementShape(
      [
        'Relevé de compte',
        '01/10/2026 CAFE DU COIN   3,50',
        '02/10/2026 LIBRAIRIE LUNE   12,00',
        '02/10/2026 MAGASIN BLEU   45,10',
        '03/10/2026 VIREMENT SALAIRE   1 234,56',
        '',
        'Solde au 31/10/2026   450,10',
      ].join('\n'),
      pMax: 2,
    );

    expect(vShape.first, '6 lignes, 5 avec une date, 5 finissant par un montant');
    expect(vShape, hasLength(3));
    expect(vShape[1], startsWith('2 × « 99/99/9999 a a   99,99'));
    expect(vShape.join(), isNot(contains('CAFE')));
    expect(vShape.join(), isNot(contains('450')));
  });

  test('un texte sans date ni montant ne donne que le compte des lignes', () {
    expect(statementShape('bonjour\nmonde'), [
      '2 lignes, 0 avec une date, 0 finissant par un montant',
    ]);
  });
}
