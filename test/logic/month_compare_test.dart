import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/month_compare.dart';
import 'package:jalon/logic/statement_categories.dart';

void main() {
  test('deux mois côte à côte, les plus gros écarts en tête, sans revenus ni épargne', () {
    final vRows = compareMonths(
      {StatementCategory.groceries: 30000, StatementCategory.income: 200000},
      {
        StatementCategory.groceries: 45000,
        StatementCategory.leisure: 8000,
        StatementCategory.savings: 5000,
      },
    );

    expect(vRows.map((pOne) => pOne.category), [
      StatementCategory.groceries,
      StatementCategory.leisure,
    ]);
    expect(vRows.first.delta, 15000);
    expect(vRows.last.firstCents, 0);
  });
}
