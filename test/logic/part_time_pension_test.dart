import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/part_time_pension.dart';

void main() {
  test('un salaire courant valide les quatre trimestres, les points suivent le taux', () {
    final vView = pensionView(pYear: 2026, pMonthlyGrossCents: 240000, pActivityPercent: 80)!;

    expect(vView.quarters, 4);
    expect(vView.full, isTrue);
    expect(vView.thresholdCents, 180300);
    expect(vView.pointsPercent, 80);
  });

  test('un petit salaire n\'en valide qu\'une partie', () {
    final vView = pensionView(pYear: 2026, pMonthlyGrossCents: 50000, pActivityPercent: 20)!;

    expect(vView.quarters, 3);
    expect(vView.full, isFalse);
    final vTiny = pensionView(pYear: 2026, pMonthlyGrossCents: 30000, pActivityPercent: 10)!;
    expect(vTiny.quarters, 1);
  });

  test('année sans seuil connu, sans brut ou taux hors plage', () {
    expect(pensionView(pYear: 2024, pMonthlyGrossCents: 240000, pActivityPercent: 100), isNull);
    expect(pensionView(pYear: 2026, pMonthlyGrossCents: null, pActivityPercent: 100), isNull);
    expect(pensionView(pYear: 2026, pMonthlyGrossCents: 0, pActivityPercent: 100), isNull);
    final vLow = pensionView(pYear: 2026, pMonthlyGrossCents: 240000, pActivityPercent: 5)!;
    expect(vLow.pointsPercent, 10);
  });
}
