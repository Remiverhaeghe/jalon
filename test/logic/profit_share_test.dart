import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/payslips.dart';
import 'package:jalon/logic/profit_share.dart';

void main() {
  test('le total d\'une année se lit sur ses bulletins', () {
    final vSlips = [
      PayslipFacts(period: DateTime(2025, 12), profitShareCents: 90000),
      PayslipFacts(period: DateTime(2026, 3), profitShareCents: 20000),
      PayslipFacts(period: DateTime(2026, 6), profitShareCents: 5000),
    ];

    expect(profitShareOfYear(vSlips, 2026), 25000);
    expect(profitShareOfYear(vSlips, 2025), 90000);
    expect(profitShareOfYear(vSlips, 2024), 0);
  });

  test('perçu : CSG/CRDS puis impôt ; placé : CSG/CRDS seulement', () {
    final vNet = profitShareNet(100000, pTaxPermille: 110)!;

    // 1 000,00 € − 9,7 % = 903,00 € ; moins 11 % d'impôt = 803,67 €
    expect(vNet.placedCents, 90300);
    expect(vNet.cashedCents, 80367);
    expect(vNet.grossCents, 100000);
  });

  test('sans montant ou avec un taux absurde : rien', () {
    expect(profitShareNet(0), isNull);
    expect(profitShareNet(100000, pTaxPermille: 700), isNull);
    expect(profitShareNet(100000, pTaxPermille: -1), isNull);
  });
}
