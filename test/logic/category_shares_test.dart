import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/category_shares.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/logic/statement_categories.dart';

StatementLine _line(int pMonth, String pLabel, int pCents) =>
    StatementLine(date: DateTime(2026, pMonth, 5), label: pLabel, cents: pCents);

void main() {
  test('les parts écartent revenus et épargne, la plus grosse d\'abord, en pourcentages', () {
    final vShares = categoryShares({
      StatementCategory.income: 200000,
      StatementCategory.savings: 50000,
      StatementCategory.housing: 60000,
      StatementCategory.groceries: 20000,
      StatementCategory.leisure: 20000,
      StatementCategory.fees: 0,
    });

    expect(vShares.map((pShare) => pShare.category), [
      StatementCategory.housing,
      StatementCategory.groceries,
      StatementCategory.leisure,
    ]);
    expect(vShares.map((pShare) => pShare.percent), [60, 20, 20]);
    expect(categoryShares({StatementCategory.income: 1000}), isEmpty);
  });

  test('dernier mois et période entière ne comptent pas les mêmes lignes', () {
    final vLines = [
      _line(10, 'Loyer Test', -50000),
      _line(11, 'CARTE Carrefour Test', -9000),
      _line(11, 'VIR Salaire Test', 200000),
    ];

    final vLast = lastMonthSpending(vLines);
    final vAll = periodSpending(vLines);

    expect(vLast[StatementCategory.groceries], 9000);
    expect(vLast[StatementCategory.housing], isNull);
    expect(vAll[StatementCategory.housing], 50000);
    expect(lastMonthSpending(const []), isEmpty);
  });

  test('le rang de la part touchée suit le tour depuis le haut, dans le sens des aiguilles', () {
    const vShares = [
      CategoryShare(category: StatementCategory.groceries, cents: 6000, percent: 60),
      CategoryShare(category: StatementCategory.bills, cents: 3000, percent: 30),
      CategoryShare(category: StatementCategory.health, cents: 1000, percent: 10),
    ];

    expect(shareIndexAtTurn(vShares, 0.05), 0);
    expect(shareIndexAtTurn(vShares, 0.7), 1);
    expect(shareIndexAtTurn(vShares, 0.95), 2);
    expect(shareIndexAtTurn(vShares, 1.05), 0);
    expect(shareIndexAtTurn(vShares, -0.05), 2);
    expect(shareIndexAtTurn(const [], 0.5), isNull);
  });
}
