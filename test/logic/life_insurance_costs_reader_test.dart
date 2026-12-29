import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/life_insurance_costs_reader.dart';

void main() {
  test('le total versé, les frais et la date d\'effet se lisent dans un relevé fictif', () {
    const vText = '''
Date d'effet du contrat : 12/03/2015
Total des versements : 15 000,00 €
Frais de gestion sur le support en euros : 0,85 %
Frais sur versements : 2,00 %
''';

    final vCosts = readLifeInsuranceCosts(vText)!;

    expect(vCosts.investedCents, 1500000);
    expect(vCosts.annualFeeBp, 85);
    expect(vCosts.entryFeeBp, 200);
    expect(vCosts.openedOn, DateTime(2015, 3, 12));
  });

  test('rien de lisible : null ; un pourcentage absurde est ignoré', () {
    expect(readLifeInsuranceCosts('Bonjour, voici votre relevé.'), isNull);
    expect(readLifeInsuranceCosts('Frais de gestion : 85 %')?.annualFeeBp, isNull);
    expect(readLifeInsuranceCosts('Rappel total des versements : 1 000 €'), isNull);
  });

  test('la répartition entre fonds en euros et unités de compte se lit aussi', () {
    const vText = '''
Fonds en euros : 12 000,00 €
Unités de compte : 8 000,00 €
Frais de gestion sur les unités de compte : 0,85 %
''';

    final vCosts = readLifeInsuranceCosts(vText)!;

    expect(vCosts.euroCents, 1200000);
    expect(vCosts.unitsCents, 800000);
    expect(vCosts.annualFeeBp, 85);
  });
}
