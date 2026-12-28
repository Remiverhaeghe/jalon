import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/home_insurance_reader.dart';

const _text = '''
 Votre contrat : Assurance Habitation
                    CONTRAT HABITATION
                  CONDITIONS PARTICULIERES
Contrat : XX 0000000       Date d'effet :     10 août 2026 à 00:00
Acte : Affaire nouvelle    Date d'échéance annuelle :    10 août
Votre cotisation annuelle TTC
Total annuel                                         345,67 €
dont cotisation catastrophes naturelles                 9,00 €
''';

void main() {
  test('les conditions particulières donnent la cotisation annuelle et l\'échéance', () {
    final vResult = readHomeInsurance(_text)!;

    expect(vResult.annualCents, 34567);
    expect(vResult.month, 8);
    expect(vResult.day, 10);
  });

  test('un autre texte, ou sans cotisation ou sans échéance, n\'est pas lu', () {
    expect(readHomeInsurance('Facture'), isNull);
    expect(readHomeInsurance(_text.replaceAll('Total annuel', 'Autre')), isNull);
    expect(readHomeInsurance(_text.replaceAll('Date d\'échéance annuelle', 'Date')), isNull);
  });

  test('le premier du mois s\'écrit « 1er »', () {
    expect(readHomeInsurance(_text.replaceAll('10 août\n', '1er mars\n'))!.day, 1);
  });
}
