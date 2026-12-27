import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/annual_balance.dart';
import 'package:jalon/logic/statement.dart';

List<StatementLine> _year(int pYear, List<int> pMonths, int pSpentCents) => [
  for (final vMonth in pMonths) ...[
    StatementLine(
      date: DateTime(pYear, vMonth, 2),
      label: 'SALAIRE ENTREPRISE TEST',
      cents: 200000,
    ),
    StatementLine(
      date: DateTime(pYear, vMonth, 10),
      label: 'CARREFOUR MARKET',
      cents: -pSpentCents,
    ),
  ],
];

void main() {
  test('le bilan somme les mois lus de la dernière année et compare aux mêmes mois d\'avant', () {
    final vBalance = annualBalance([
      ..._year(2025, [1, 2, 3], 80000),
      ..._year(2026, [1, 2, 3], 100000),
    ])!;

    expect(vBalance.year, 2026);
    expect(vBalance.months, 3);
    expect(vBalance.incomeCents, 600000);
    expect(vBalance.spentCents, 300000);
    expect(vBalance.leftCents, 300000);
    expect(vBalance.previousSpentCents, 240000);
    expect(vBalance.spentChangePercent, 25);
  });

  test('sans les mêmes mois l\'an dernier, pas de comparaison', () {
    final vBalance = annualBalance([
      ..._year(2025, [1, 2], 80000),
      ..._year(2026, [1, 2, 3], 100000),
    ])!;

    expect(vBalance.previousSpentCents, isNull);
    expect(vBalance.spentChangePercent, isNull);
  });

  test('moins de trois mois lus ou rien du tout : pas de bilan', () {
    expect(annualBalance(_year(2026, [1, 2], 100000)), isNull);
    expect(annualBalance(const []), isNull);
  });
}
