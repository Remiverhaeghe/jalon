import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/tax_notice.dart';

void main() {
  test('le taux est lu après « taux de prélèvement »', () {
    expect(readTaxRate('Avis\nVotre taux de prélèvement à la source : 12,5 %'), 12.5);
    expect(readTaxRate('TAUX PERSONNALISÉ 7 %'), 7);
    expect(readTaxRate('Taux du foyer\u00a0: 0,0\u00a0%'), 0);
  });

  test('un texte sans taux, ou un taux absurde, ne donne rien', () {
    expect(readTaxRate('Montant à payer 1 200 %'), isNull);
    expect(readTaxRate('taux de prélèvement : 80 %'), isNull);
    expect(readTaxRate(''), isNull);
  });

  test('le revenu fiscal de référence se lit en centimes', () {
    expect(readReferenceIncome('Revenu fiscal de référence : 45 230 €'), 4523000);
    expect(readReferenceIncome('REVENU FISCAL DE RÉFÉRENCE\u00a012\u00a0500,50 EUR'), 1250050);
    expect(readReferenceIncome('Revenu fiscal de référence : 45.230 €'), 4523000);
    expect(readReferenceIncome('revenu fiscal de référence 0 €'), isNull);
    expect(readReferenceIncome('Montant à payer 1 200 €'), isNull);
  });

  test('le nombre de parts se lit, sinon rien', () {
    expect(readParts('Nombre de parts : 2,5'), 2.5);
    expect(readParts('Nombre de parts 1'), 1);
    expect(readParts('nombre de parts : 80'), isNull);
    expect(readParts('rien ici'), isNull);
  });

  test('un avis complet donne les trois valeurs', () {
    const vText =
        'Votre taux de prélèvement : 7,5 %\n'
        'Revenu fiscal de référence : 38 400 €\nNombre de parts : 2';
    final vFigures = readTaxNotice(vText);

    expect(vFigures.rate, 7.5);
    expect(vFigures.incomeCents, 3840000);
    expect(vFigures.parts, 2);
    expect(readTaxNotice('rien').rate, isNull);
  });
}
