import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/cash_flow.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/logic/statement_accounts.dart';

StatementLine _line(int pMonth, String pLabel, int pCents) =>
    StatementLine(date: DateTime(2026, pMonth, 5), label: pLabel, cents: pCents);

void main() {
  test('entrées, sorties et épargne de chaque mois, sans compter l\'épargne en dépense', () {
    final vMonths = cashFlow([
      _line(10, 'Salaire fictif', 200000),
      _line(10, 'Carrefour', -50000),
      _line(10, 'VIR LIVRET A', -30000),
      _line(11, 'Salaire fictif', 200000),
      _line(11, 'Carrefour', -60000),
    ]);

    expect(vMonths, hasLength(2));
    expect(vMonths.first.incomeCents, 200000);
    expect(vMonths.first.spentCents, 50000);
    expect(vMonths.first.savedCents, 30000);
    expect(vMonths.first.savedPercent, 15);
    expect(vMonths.last.savedCents, 0);
    expect(vMonths.last.leftCents, 140000);
  });

  test('seuls les derniers mois demandés sont gardés', () {
    final vMonths = cashFlow([
      for (var vMonth = 1; vMonth <= 6; vMonth++) _line(vMonth, 'Salaire fictif', 100000),
    ], pMonths: 3);

    expect(vMonths.map((pRow) => pRow.month.month), [4, 5, 6]);
  });

  test('sans entrée, pas de part épargnée', () {
    final vMonths = cashFlow([_line(10, 'Carrefour', -1000)]);

    expect(vMonths.single.savedPercent, isNull);
  });

  test('le reste par jour divise ce qui reste par les jours restants', () {
    const vForecast = MonthForecast(
      incomeCents: 200000,
      spentCents: 100000,
      upcomingCents: 40000,
      upcomingCount: 2,
      daysLeft: 10,
    );
    const vOver = MonthForecast(
      incomeCents: 1000,
      spentCents: 5000,
      upcomingCents: 0,
      upcomingCount: 0,
      daysLeft: 4,
    );
    const vLastDay = MonthForecast(
      incomeCents: 3000,
      spentCents: 1000,
      upcomingCents: 0,
      upcomingCount: 0,
      daysLeft: 0,
    );

    expect(vForecast.perDayCents, 6000);
    expect(vOver.perDayCents, -1000);
    expect(vLastDay.perDayCents, 2000);
  });

  test('l\'épargne moyenne se calcule sur les derniers mois', () {
    CashFlowMonth month(int pMonth, int pSaved) => CashFlowMonth(
      month: DateTime(2026, pMonth),
      incomeCents: 100000,
      spentCents: 50000,
      savedCents: pSaved,
    );

    expect(averageSavedCents([month(1, 10000), month(2, 30000)]), 20000);
    expect(
      averageSavedCents([month(1, 90000), month(2, 10000), month(3, 30000)], pMonths: 2),
      20000,
    );
    expect(averageSavedCents(const []), 0);
  });
}
