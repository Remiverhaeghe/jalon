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

  // Texte fictif, dans la mise en page d'un avis : renvois de bas de page, points de conduite.
  const vSheet = '''
Impôt et prélèvements sociaux sur les revenus de 2025
Salaires, pensions, rentes nets.............................. 31250 4000 35250
Revenu brut global.............................................. 36000
Revenu imposable............................................... 32400
IMPOT NET
Total de l'impôt sur le revenu net........................... 2150
Revenu fiscal de référence 12.............................. 34800
Impôt sur le revenu 2025 dû 12: 2150
''';

  test('le revenu fiscal de référence passe le renvoi de bas de page', () {
    expect(readReferenceIncome(vSheet), 3480000);
    expect(readReferenceIncome('Revenu fiscal de référence 3 ........ 34 800'), 3480000);
  });

  test('un avis donne l\'année, le revenu imposable, le revenu de référence et l\'impôt net', () {
    final vRead = readTaxSheet(vSheet);

    expect(vRead.year, 2025);
    expect(vRead.taxableIncomeCents, 3240000);
    expect(vRead.referenceIncomeCents, 3480000);
    expect(vRead.netTaxCents, 215000);
    expect(taxSheetIncome(vRead), 3240000);
    expect(taxSheetIsEmpty(vRead), isFalse);
  });

  test('un impôt net à zéro est une valeur lue', () {
    final vRead = readTaxSheet('Total de l\'impôt sur le revenu net........ 0');

    expect(vRead.netTaxCents, 0);
    expect(vRead.referenceIncomeCents, isNull);
  });

  test('le revenu de référence remplace le revenu imposable quand il manque', () {
    final vRead = readTaxSheet('Revenu fiscal de référence 4 ........ 34800');

    expect(vRead.taxableIncomeCents, isNull);
    expect(taxSheetIncome(vRead), 3480000);
  });

  test('l\'année la plus citée l\'emporte, à égalité la plus récente', () {
    expect(readTaxYear('revenus de 2024 ... revenus de 2025 ... revenus de 2025'), 2025);
    expect(readTaxYear('revenus de 2024 ... revenus de 2025'), 2025);
    expect(readTaxYear('Avis d\'impôt sans année'), isNull);
  });

  test('un texte sans avis ne donne rien', () {
    final vRead = readTaxSheet('Facture d\'électricité de décembre');

    expect(taxSheetIsEmpty(vRead), isTrue);
    expect(taxSheetIncome(vRead), isNull);
  });
}
