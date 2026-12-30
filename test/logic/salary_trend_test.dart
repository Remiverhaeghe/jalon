import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/payslips.dart';
import 'package:jalon/logic/salary_trend.dart';

PayslipFacts _slip(int pYear, int pMonth, {int? gross, int? net}) =>
    PayslipFacts(period: DateTime(pYear, pMonth), grossCents: gross, netCents: net);

void main() {
  test('les douze derniers mois, du plus ancien au plus récent', () {
    final vPoints = salaryTrend([
      _slip(2026, 11, gross: 200000),
      _slip(2025, 10, gross: 100000),
      _slip(2025, 12, gross: 150000),
      _slip(2026, 1, gross: 160000),
    ]);

    expect([for (final vPoint in vPoints) vPoint.cents], [150000, 160000, 200000]);
    expect(vPoints.first.period, DateTime(2025, 12));
  });

  test('le net remplace le brut absent, un bulletin vide est ignoré', () {
    final vPoints = salaryTrend([
      _slip(2026, 9, net: 120000),
      _slip(2026, 10),
      _slip(2026, 11, gross: 200000),
    ]);

    expect([for (final vPoint in vPoints) vPoint.cents], [120000, 200000]);
  });

  test('moins de deux points, pas de courbe', () {
    expect(salaryTrend(const []), isEmpty);
    expect(salaryTrend([_slip(2026, 11, gross: 200000)]), isEmpty);
    expect(salaryTrend([_slip(2026, 10, gross: 1), _slip(2026, 11)]), isEmpty);
  });
}
