import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/family_trend.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/logic/statement_categories.dart';

StatementLine _line(int pMonth, String pLabel, int pCents) =>
    StatementLine(date: DateTime(2026, pMonth, 5), label: pLabel, cents: pCents);

void main() {
  test('chaque famille du dernier mois face à la moyenne des mois d\'avant', () {
    final vTrends = familyTrends([
      _line(9, 'Carrefour', -40000),
      _line(10, 'Carrefour', -60000),
      _line(11, 'Carrefour', -75000),
      _line(11, 'Netflix', -1500),
      _line(11, 'Salaire fictif', 300000),
    ]);

    final vGroceries = vTrends.firstWhere(
      (pTrend) => pTrend.category == StatementCategory.groceries,
    );
    expect(vGroceries.nowCents, 75000);
    expect(vGroceries.averageCents, 50000);
    expect(vGroceries.percent, 50);
    final vLeisure = vTrends.firstWhere((pTrend) => pTrend.category == StatementCategory.leisure);
    expect(vLeisure.percent, isNull);
    expect(vTrends.first.category, StatementCategory.groceries);
  });

  test('sans mois d\'avant, rien', () {
    expect(familyTrends([_line(11, 'Carrefour', -75000)]), isEmpty);
  });

  test('les petites familles ne comptent pas', () {
    final vTrends = familyTrends([_line(10, 'Carrefour', -60000), _line(11, 'Netflix', -500)]);

    expect(vTrends, isEmpty);
  });
}
