import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/payslip_tax_check.dart';
import 'package:jalon/logic/payslips.dart';
import 'package:jalon/logic/tax_history.dart';

PayslipFacts _december({int? yearTaxable, int year = 2026, int month = 12}) =>
    PayslipFacts(period: DateTime(year, month), yearTaxableCents: yearTaxable);

void main() {
  const vNotice = TaxNotice(year: 2026, incomeCents: 2700000, taxCents: 150000);

  group('payslipTaxableCheck', () {
    test('le revenu proche de 90 % du net imposable de décembre est cohérent', () {
      final vCheck = payslipTaxableCheck(vNotice, [_december(yearTaxable: 3000000)]);

      expect(vCheck.state, PayslipTaxState.ok);
      expect(vCheck.percent, 90);
      expect(vCheck.taxableCents, 3000000);
    });

    test('un écart net est signalé', () {
      final vCheck = payslipTaxableCheck(vNotice, [_december(yearTaxable: 4000000)]);

      expect(vCheck.state, PayslipTaxState.gap);
      expect(vCheck.percent, 68);
    });

    test('sans bulletin de décembre de l\'année, ou sans cumul, rien n\'est dit', () {
      expect(
        payslipTaxableCheck(vNotice, [_december(yearTaxable: 3000000, month: 11)]).state,
        PayslipTaxState.unknown,
      );
      expect(
        payslipTaxableCheck(vNotice, [_december(yearTaxable: 3000000, year: 2025)]).state,
        PayslipTaxState.unknown,
      );
      expect(payslipTaxableCheck(vNotice, [_december()]).state, PayslipTaxState.unknown);
      expect(
        payslipTaxableCheck(
          const TaxNotice(year: 2026, incomeCents: 0, taxCents: 0),
          [_december(yearTaxable: 3000000)],
        ).state,
        PayslipTaxState.unknown,
      );
    });
  });
}
