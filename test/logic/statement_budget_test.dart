import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/logic/statement_budget.dart';
import 'package:jalon/logic/statement_categories.dart';

StatementLine line(int pMonth, String pLabel, int pCents) =>
    StatementLine(date: DateTime(2026, pMonth, 10), label: pLabel, cents: pCents);

void main() {
  test('sans ligne, aucun plafond', () {
    expect(suggestBudgets(const []), isEmpty);
  });

  test('la moyenne mensuelle est arrondie aux 5 € au-dessus', () {
    final vLimits = suggestBudgets([
      line(9, 'CARTE Carrefour Demo', -41200),
      line(10, 'CARTE Carrefour Demo', -43000),
    ]);

    expect(vLimits[StatementCategory.groceries], 42500);
  });

  test('une moyenne déjà ronde ne monte pas', () {
    expect(
      suggestBudgets([line(10, 'CARTE Carrefour Demo', -40000)])[StatementCategory.groceries],
      40000,
    );
  });

  test('les revenus, le logement, l\'épargne et le très petit n\'ont pas de plafond', () {
    final vLimits = suggestBudgets([
      line(10, 'VIR Salaire Demo', 200000),
      line(10, 'PRLV Loyer Demo', -70000),
      line(10, 'VIR LIVRET A', -20000),
      line(10, 'CARTE Carrefour Demo', -300),
    ]);

    expect(vLimits, isEmpty);
  });
}
