import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/month_lights.dart';
import 'package:jalon/logic/month_report.dart';
import 'package:jalon/logic/statement.dart';

void main() {
  StatementLine line(int pMonth, int pDay, String pLabel, int pCents) =>
      StatementLine(date: DateTime(2026, pMonth, pDay), label: pLabel, cents: pCents);

  test('sans ligne, pas de bilan', () {
    expect(monthReport(const []), isNull);
  });

  test('le bilan donne le reste, l\'écart de dépenses et le feu du dernier mois', () {
    final vReport = monthReport([
      line(1, 2, 'VIREMENT SALAIRE EXEMPLE', 200000),
      line(1, 5, 'CARTE SUPERMARCHE FICTIF', -100000),
      line(2, 2, 'VIREMENT SALAIRE EXEMPLE', 200000),
      line(2, 5, 'CARTE SUPERMARCHE FICTIF', -120000),
    ])!;

    expect(vReport.month, DateTime(2026, 2));
    expect(vReport.flow.leftCents, 80000);
    expect(vReport.spentChangePercent, 20);
    expect(vReport.light, MonthLight.good);
    expect(vReport.priceChanges, isEmpty);
  });

  test('un seul mois lu : pas d\'écart, et un abonnement qui change de prix est relevé', () {
    final vOne = monthReport([line(3, 2, 'CARTE SUPERMARCHE FICTIF', -5000)])!;

    expect(vOne.spentChangePercent, isNull);
    expect(vOne.light, isNull);

    final vSubs = monthReport([
      for (final vMonth in [1, 2, 3, 4])
        line(vMonth, 10, 'PRLV STREAMING FICTIF', vMonth == 4 ? -1099 : -999),
      line(4, 2, 'VIREMENT SALAIRE EXEMPLE', 200000),
    ])!;

    expect(vSubs.priceChanges.single.previousCents, 999);
    expect(vSubs.priceChanges.single.cents, 1099);
  });
}
