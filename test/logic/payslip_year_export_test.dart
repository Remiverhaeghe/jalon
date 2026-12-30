import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/payslip_year_export.dart';
import 'package:jalon/logic/payslips.dart';

void main() {
  test('une ligne par mois de l\'année, dans l\'ordre, le dernier bulletin du mois gagne', () {
    final vRows = payslipYearRows(2026, [
      PayslipFacts(period: DateTime(2026, 3), grossCents: 300000, netCents: 220000),
      PayslipFacts(period: DateTime(2026, 1), grossCents: 290000, taxableCents: 250000),
      PayslipFacts(
        period: DateTime(2026, 3),
        grossCents: 310000,
        netCents: 230000,
        bonusCents: 5000,
      ),
      PayslipFacts(period: DateTime(2025, 12), grossCents: 1),
    ]);

    expect(vRows.map((pOne) => pOne.month), [1, 3]);
    expect(vRows.first.taxableCents, 250000);
    expect(vRows.last.grossCents, 310000);
    expect(vRows.last.bonusCents, 5000);
  });

  test('les totaux comptent un montant absent pour zéro', () {
    final vTotals = payslipYearTotals(
      payslipYearRows(2026, [
        PayslipFacts(period: DateTime(2026, 1), grossCents: 100, netCents: 80),
        PayslipFacts(period: DateTime(2026, 2), taxableCents: 90, bonusCents: 10),
      ]),
    );

    expect(vTotals.months, 2);
    expect(vTotals.grossCents, 100);
    expect(vTotals.taxableCents, 90);
    expect(vTotals.netCents, 80);
    expect(vTotals.bonusCents, 10);
  });

  test('sans bulletin de l\'année : rien', () {
    expect(payslipYearRows(2026, [PayslipFacts(period: DateTime(2025, 5))]), isEmpty);
    expect(payslipYearTotals(const []).months, 0);
  });
}
