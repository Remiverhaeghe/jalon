import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/income_tax.dart';

void main() {
  test('une personne seule : barème par tranches', () {
    final vEstimate = estimateIncomeTax(4000000, 1, pCouple: false);

    expect(vEstimate.taxCents, 510399);
    expect(vEstimate.marginalRatePercent, 30);
    expect(vEstimate.averageRatePercent, closeTo(12.76, 0.01));
  });

  test('un couple sans enfant : le quotient divise par deux parts', () {
    expect(estimateIncomeTax(6000000, 2, pCouple: true).taxCents, 420798);
  });

  test('un enfant : l\'avantage du quotient est plafonné par demi-part', () {
    expect(estimateIncomeTax(9000000, 2.5, pCouple: true).taxCents, 1140098);
  });

  test('la décote efface ou réduit un petit impôt', () {
    expect(estimateIncomeTax(2000000, 1, pCouple: false).taxCents, 44511);
    expect(estimateIncomeTax(1500000, 1, pCouple: false).taxCents, 0);
  });

  test('un revenu nul ou négatif ne donne rien, et les parts ne descendent pas sous la base', () {
    final vNone = estimateIncomeTax(-5, 1, pCouple: false);

    expect(vNone.taxCents, 0);
    expect(vNone.averageRatePercent, 0);
    expect(vNone.marginalRatePercent, 0);
    expect(
      estimateIncomeTax(6000000, 1, pCouple: true).taxCents,
      estimateIncomeTax(6000000, 2, pCouple: true).taxCents,
    );
  });

  test('les hautes tranches montent jusqu\'à 45 %', () {
    expect(estimateIncomeTax(30000000, 1, pCouple: false).marginalRatePercent, 45);
    expect(estimateIncomeTax(10000000, 1, pCouple: false).marginalRatePercent, 41);
  });
}
