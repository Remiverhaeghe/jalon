import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/pension_reader.dart';

void main() {
  test('une estimation donne la pension mensuelle et l\'année de départ', () {
    const vText = '''
Estimation retraite
Montant mensuel brut estimé : 1 450,00 €
Votre départ à 64 ans en 2043
''';

    final vReading = readPension(vText);

    expect(vReading.monthlyCents, 145000);
    expect(vReading.departYear, 2043);
    expect(vReading.isEmpty, isFalse);
  });

  test('le montant peut être sur la ligne suivante', () {
    final vReading = readPension('Votre retraite estimée par mois\n980,50 €\n');

    expect(vReading.monthlyCents, 98050);
    expect(vReading.departYear, isNull);
  });

  test('un montant hors du plausible ou sans mot de retraite est ignoré', () {
    expect(readPension('Pension mensuelle estimée 12 €').monthlyCents, isNull);
    expect(readPension('Loyer mensuel 900,00 €').monthlyCents, isNull);
    expect(readPension('Rien à lire ici').isEmpty, isTrue);
  });

  test('les trimestres validés se lisent sur le total du relevé de carrière', () {
    final vReading = readPension(
      'Relevé de carrière\nTrimestres validés en 2024 : 4\nTotal des trimestres validés : 128',
    );

    expect(vReading.quarters, 128);
    expect(vReading.isEmpty, isFalse);
    expect(readPension('Aucun trimestre ici').quarters, isNull);
  });
}
