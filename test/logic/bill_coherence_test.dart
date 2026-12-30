import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/bill_coherence.dart';

void main() {
  test('hors taxes plus TVA égale le total : la facture est cohérente', () {
    const vText = '''
Total HT                       100,00 €
TVA 20 %                        20,00 €
Total TTC                      120,00 €
''';

    final vResult = checkBillCoherence(vText);

    expect(vResult.ok, isTrue);
    expect(vResult.checked, 1);
    expect(vResult.chequeCents, isNull);
  });

  test('un total qui ne tombe pas juste est signalé', () {
    const vText = '''
Total HT                       100,00 €
TVA                             20,00 €
Total TTC                      125,00 €
''';

    final vResult = checkBillCoherence(vText);

    expect(vResult.ok, isFalse);
    expect(vResult.failed, 1);
  });

  test('le chèque énergie déduit se lit et le net à payer le suit', () {
    const vText = '''
Total TTC                      200,00 €
Chèque énergie                -150,00 €
Net à payer                     50,00 €
''';

    final vResult = checkBillCoherence(vText);

    expect(vResult.chequeCents, 15000);
    expect(vResult.ok, isTrue);
    expect(checkBillCoherence(vText.replaceAll('50,00', '60,00')).ok, isFalse);
  });

  test('sans rapprochement possible, la facture n\'est ni bonne ni fausse', () {
    final vResult = checkBillCoherence('Facture\nTotal TTC 80,00 €');

    expect(vResult.checked, 0);
    expect(vResult.ok, isFalse);
    expect(vResult.failed, 0);
  });

  test('un montant avec milliers en espace se lit', () {
    const vText = 'Total HT 1 000,00 €\nTVA 200,00 €\nTotal TTC 1 200,00 €';

    expect(checkBillCoherence(vText).ok, isTrue);
  });

  test('une hausse de 10 % ou plus se signale, pas une baisse ni une petite hausse', () {
    expect(priceRisePercent(1000, 1100), 10);
    expect(priceRisePercent(1000, 2500), 150);
    expect(priceRisePercent(1000, 1090), isNull);
    expect(priceRisePercent(1000, 900), isNull);
    expect(priceRisePercent(0, 900), isNull);
    expect(priceRisePercent(1000, 1050, pMinPercent: 5), 5);
  });
}
