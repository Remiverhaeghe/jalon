import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/budget_plan.dart';
import 'package:jalon/logic/savings.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/logic/statement_categories.dart';

StatementLine _groceries(int pMonth, int pCents) =>
    StatementLine(date: DateTime(2026, pMonth, 10), label: 'CARTE Carrefour Test', cents: -pCents);

void main() {
  final vMonth = DateTime(2026, 12);

  group('suggestedLimit', () {
    test('médiane des trois mois d\'avant, arrondie aux 10 € au-dessus', () {
      final vLines = [
        _groceries(9, 28000),
        _groceries(10, 31500),
        _groceries(11, 32000),
        _groceries(12, 99000),
      ];

      expect(suggestedLimit(vLines, StatementCategory.groceries, vMonth), 32000);
    });

    test('rien avec un seul mois lu, une médiane sous 10 € ou une autre famille', () {
      expect(suggestedLimit([_groceries(11, 30000)], StatementCategory.groceries, vMonth), isNull);
      expect(
        suggestedLimit(
          [_groceries(10, 500), _groceries(11, 500)],
          StatementCategory.groceries,
          vMonth,
        ),
        isNull,
      );
      expect(
        suggestedLimit(
          [_groceries(10, 30000), _groceries(11, 30000)],
          StatementCategory.transport,
          vMonth,
        ),
        isNull,
      );
    });
  });

  group('budgetCarry', () {
    final vLines = [_groceries(9, 20000), _groceries(10, 25000), _groceries(11, 40000)];

    test('ce qui n\'a pas été dépensé se reporte, jamais en négatif', () {
      final vCarry = budgetCarry(vLines, {StatementCategory.groceries: 30000}, vMonth);

      expect(vCarry[StatementCategory.groceries], 10000 + 5000 - 10000);
      expect(
        budgetCarry(vLines, {StatementCategory.groceries: 20000}, vMonth),
        isNot(contains(StatementCategory.groceries)),
      );
    });

    test('le report est limité à deux fois le plafond', () {
      final vCarry = budgetCarry(
        [_groceries(9, 100), _groceries(10, 100), _groceries(11, 100)],
        {StatementCategory.groceries: 30000},
        vMonth,
      );

      expect(vCarry[StatementCategory.groceries], 60000);
    });

    test('pas de report sans mois lu ni sans plafond', () {
      expect(budgetCarry(const [], {StatementCategory.groceries: 30000}, vMonth), isEmpty);
      expect(budgetCarry(vLines, {StatementCategory.groceries: 0}, vMonth), isEmpty);
    });
  });

  group('objectif avec échéance', () {
    SavingsGoal goal({DateTime? pDue, int pSaved = 20000}) => SavingsGoal(
      id: 'g',
      name: 'Fêtes test',
      targetCents: 100000,
      savedCents: pSaved,
      dueMonth: pDue,
    );

    test('ce qu\'il faut mettre de côté chaque mois pour être prêt', () {
      final vNow = DateTime(2026, 12, 6);

      expect(goal(pDue: DateTime(2027, 6)).neededMonthlyCents(vNow), 13334);
      expect(goal(pDue: DateTime(2026, 12)).neededMonthlyCents(vNow), 80000);
      expect(goal(pDue: DateTime(2026, 6)).neededMonthlyCents(vNow), 80000);
      expect(goal().neededMonthlyCents(vNow), isNull);
    });

    test('l\'échéance se range en JSON et se garde à la copie', () {
      final vBack = SavingsGoal.fromJson(goal(pDue: DateTime(2027, 6)).toJson())!;

      expect(vBack.dueMonth, DateTime(2027, 6));
      expect(vBack.copyWith(name: 'Autre').dueMonth, DateTime(2027, 6));
      expect(vBack.copyWith(clearDue: true).dueMonth, isNull);
      expect(SavingsGoal.fromJson(goal().toJson())!.dueMonth, isNull);
    });
  });
}
