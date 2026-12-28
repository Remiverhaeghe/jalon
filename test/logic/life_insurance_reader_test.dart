import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/life_insurance_reader.dart';

void main() {
  test('la valeur de l\'épargne se lit, pas le rappel de l\'an dernier', () {
    const vText = '''
RELEVÉ ANNUEL DE SITUATION DE VOTRE CONTRAT FICTIF
= Rappel de la valeur de votre épargne au 31/12/2024 9.999,99 €
+ Evolution de l'épargne en 2025 +120 €
= Valeur de votre épargne au 31/12/2025 12 345,67 €
''';

    final vSheet = readLifeInsurance(vText)!;

    expect(vSheet.cents, 1234567);
    expect(vSheet.asOf, DateTime(2025, 12, 31));
  });

  test('un montant sans virgule est en euros entiers', () {
    expect(readLifeInsurance('Valeur de votre épargne au 31/12/2025 12345€')!.cents, 1234500);
  });

  test('sans ligne de valeur, ou sans montant, rien n\'est lu', () {
    expect(readLifeInsurance('Facture'), isNull);
    expect(readLifeInsurance('Valeur de votre épargne au 31/12/2025 ?'), isNull);
    expect(readLifeInsurance('Rappel de la valeur de votre épargne au 31/12/2024 100 €'), isNull);
  });

  test('plusieurs valeurs : la plus récente est gardée', () {
    const vText = '''
Valeur de votre épargne au 31/12/2024 100 €
Valeur de votre épargne au 31/12/2025 200 €
Valeur de votre épargne au 30/06/2025 150 €
''';

    expect(readLifeInsurance(vText)!.cents, 20000);
  });
}
