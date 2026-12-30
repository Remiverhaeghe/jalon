import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/payslips.dart';
import 'package:jalon/logic/tax_history.dart';
import 'package:jalon/logic/year_income.dart';

PayslipFacts _slip(
  int pMonth, {
  int? taxable,
  int? before,
  int? net,
  int? yearTaxable,
  int bonus = 0,
  int year = 2026,
}) => PayslipFacts(
  period: DateTime(year, pMonth),
  taxableCents: taxable,
  netBeforeTaxCents: before,
  netCents: net,
  yearTaxableCents: yearTaxable,
  bonusCents: bonus,
);

void main() {
  group('monthLights', () {
    test('un feu par mois, la prime n\'alerte pas', () {
      final vLights = monthLights(
        2026,
        [_slip(1), _slip(2), _slip(3), _slip(1, year: 2025)],
        [
          PayslipFinding(kind: PayslipFindingKind.baseDrop, period: DateTime(2026, 2)),
          PayslipFinding(kind: PayslipFindingKind.bonus, period: DateTime(2026, 3)),
          PayslipFinding(kind: PayslipFindingKind.baseDrop, period: DateTime(2025, 5)),
        ],
      );

      expect(vLights, hasLength(12));
      expect(vLights[0], MonthLight.ok);
      expect(vLights[1], MonthLight.warn);
      expect(vLights[2], MonthLight.ok);
      expect(vLights[3], MonthLight.missing);
      expect(vLights[4], MonthLight.missing);
    });

    test('un signalement sans bulletin lu reste à regarder', () {
      final vLights = monthLights(2026, [], [
        PayslipFinding(kind: PayslipFindingKind.leaveExpiring, period: DateTime(2026, 5)),
      ]);

      expect(vLights[4], MonthLight.warn);
    });
  });

  group('yearIncome', () {
    test('sans bulletin de l\'année : rien', () {
      expect(yearIncome(2026, [_slip(1, year: 2025)], const []), isNull);
    });

    test('cumul lu, impôt prélevé et projection sur douze mois', () {
      final vIncome = yearIncome(
        2026,
        [
          _slip(1, taxable: 200000, before: 150000, net: 145000, yearTaxable: 200000, bonus: 5000),
          _slip(2, taxable: 200000, before: 150000, net: 145000, yearTaxable: 400000),
          _slip(3, taxable: 200000, before: 150000, net: 145000, yearTaxable: 600000),
        ],
        [
          const TaxNotice(year: 2025, incomeCents: 2000000, taxCents: 90000),
          const TaxNotice(year: 2026, incomeCents: 2400000, taxCents: 50000),
        ],
      )!;

      expect(vIncome.months, 3);
      expect(vIncome.taxableCents, 600000);
      expect(vIncome.withheldCents, 15000);
      expect(vIncome.projectedWithheldCents, 60000);
      expect(vIncome.bonusCents, 5000);
      expect(vIncome.previousTaxCents, 90000);
      expect(vIncome.noticeTaxCents, 50000);
      expect(vIncome.settlementCents, 10000);
    });

    test('sans cumul : somme des mois, pas d\'avis, pas de projection', () {
      final vIncome = yearIncome(
        2026,
        [_slip(1, taxable: 100000, before: 90000, net: 88000), _slip(2, taxable: 100000)],
        const [],
      )!;

      expect(vIncome.taxableCents, 200000);
      expect(vIncome.withheldCents, 2000);
      expect(vIncome.projectedWithheldCents, isNull);
      expect(vIncome.previousTaxCents, isNull);
      expect(vIncome.settlementCents, isNull);
    });

    test('année complète : prélevé réel contre l\'avis', () {
      final vSlips = [
        for (var vMonth = 1; vMonth <= 12; vMonth++)
          _slip(vMonth, before: vMonth == 1 ? 100 : 10000, net: vMonth == 1 ? 200 : 9000),
      ];
      final vIncome = yearIncome(2026, vSlips, [
        const TaxNotice(year: 2026, incomeCents: 1, taxCents: 10000),
      ])!;

      expect(vIncome.taxableCents, isNull);
      expect(vIncome.withheldCents, 11000);
      expect(vIncome.projectedWithheldCents, isNull);
      expect(vIncome.settlementCents, 1000);
    });
  });
}
