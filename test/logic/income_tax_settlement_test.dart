import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/income_tax_settlement.dart';

const _refund = '''
Impôt et prélèvements sociaux sur les revenus de 2025
                 Somme qui vous est remboursée
                                   1 234,00 €
Vous n'avez plus rien à payer au titre des revenus de 2025.
Vous serez remboursé par virement le 20/08/2026
''';

const _toPay = '''
Impôt et prélèvements sociaux sur les revenus de 2025
   Somme à payer
   456,78 €
   Date limite de paiement : 15/09/2026
''';

void main() {
  test('une somme remboursée se lit avec le jour du virement et l\'année', () {
    final vResult = readIncomeTaxSettlement(_refund)!;

    expect(vResult.cents, 123400);
    expect(vResult.refund, isTrue);
    expect(vResult.date, DateTime(2026, 8, 20));
    expect(vResult.year, 2025);
  });

  test('une somme à payer se lit avec sa date limite', () {
    final vResult = readIncomeTaxSettlement(_toPay)!;

    expect(vResult.cents, 45678);
    expect(vResult.refund, isFalse);
    expect(vResult.date, DateTime(2026, 9, 15));
  });

  test('sans date ni année, la somme se lit quand même', () {
    final vResult = readIncomeTaxSettlement(
      'Avis sur les revenus de la famille\n Somme à payer\n 10,00 €',
    )!;

    expect(vResult.cents, 1000);
    expect(vResult.date, isNull);
    expect(vResult.year, isNull);
  });

  test('une taxe foncière, un texte sans somme ou sans revenus ne sont pas un solde', () {
    expect(
      readIncomeTaxSettlement('Taxe foncière sur les revenus de 2025\nSomme à payer\n1,00 €'),
      isNull,
    );
    expect(readIncomeTaxSettlement('Impôt sur les revenus de 2025\nSomme à payer\nrien'), isNull);
    expect(readIncomeTaxSettlement('Somme à payer\n10,00 €'), isNull);
    expect(readIncomeTaxSettlement('Impôt sur les revenus de 2025\nAucun solde'), isNull);
  });
}
