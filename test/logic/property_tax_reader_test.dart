import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/property_tax_reader.dart';

// Texte fictif, dans la mise en page d'un avis de taxes foncières.
const _bill = '''
CENTRE DES FINANCES PUBLIQUES
  NORD  Somme à payer
  123
  VILLE  1 234,56 €
  456  Date limite de paiement : 15/10/2026
Les taxes foncières sont affectées aux collectivités territoriales.
Les progressions de ces taux sont les suivantes pour 2026 :
''';

void main() {
  test('la somme à payer, la date limite et l\'année se lisent', () {
    final vBill = readPropertyTaxBill(_bill)!;

    expect(vBill.cents, 123456);
    expect(vBill.due, DateTime(2026, 10, 15));
    expect(vBill.year, 2026);
  });

  test('un avis sans date limite ni année garde seulement la somme', () {
    final vBill = readPropertyTaxBill('Taxe foncière\nSomme à payer\n99,50 €')!;

    expect(vBill.cents, 9950);
    expect(vBill.due, isNull);
    expect(vBill.year, isNull);
  });

  test('un papier qui n\'est pas une taxe foncière, ou sans somme, ne donne rien', () {
    expect(readPropertyTaxBill('Avis d\'impôt\nSomme à payer\n10,00 €'), isNull);
    expect(readPropertyTaxBill('Taxe foncière\nSomme à payer'), isNull);
    expect(readPropertyTaxBill('Taxe foncière 2026'), isNull);
  });
}
