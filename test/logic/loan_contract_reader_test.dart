import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/loan_contract_reader.dart';

void main() {
  const vOffer = '''
OFFRE DE PRÊT IMMOBILIER (fictive)
Montant du prêt : 200 000,00 €
Frais de dossier : 1 000,00 €
Assurance emprunteur : garantie jusqu'au 05/01/2044
''';

  test("une offre de prêt donne le capital, les frais de dossier et la fin d'assurance", () {
    final vRead = readLoanContract(vOffer)!;

    expect(vRead.principalCents, 20000000);
    expect(vRead.fileFeesCents, 100000);
    expect(vRead.insuranceEnd, DateTime(2044, 1, 5));
  });

  test('un texte qui n\'est pas une offre, ou sans frais ni assurance, ne donne rien', () {
    expect(readLoanContract('Facture d\'électricité, frais de dossier : 10,00 €'), isNull);
    expect(readLoanContract('Offre de prêt fictive, montant du prêt : 5 000,00 €'), isNull);
  });

  test('une date impossible est ignorée', () {
    final vRead = readLoanContract(
      'Contrat de prêt fictif. Frais de dossier : 500 €. Assurance jusqu\'au 31/02/2044',
    )!;

    expect(vRead.insuranceEnd, isNull);
    expect(vRead.fileFeesCents, 50000);
  });
}
