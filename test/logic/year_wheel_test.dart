import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/year_budget.dart';
import 'package:jalon/logic/year_wheel.dart';

BigExpense _expense(int pMonth, int pCents) =>
    BigExpense(date: DateTime(2026, pMonth, 15), cents: pCents);

void main() {
  test('le payé et le à venir se séparent à la date du jour', () {
    final vWheel = yearWheelOf(
      [_expense(1, 10000), _expense(3, 20000), _expense(9, 30000)],
      2026,
      DateTime(2026, 6, 1),
    );

    expect(vWheel.paidCents, 30000);
    expect(vWheel.comingCents, 30000);
    expect(vWheel.paidFraction, 0.5);
    expect(vWheel.isEmpty, isFalse);
  });

  test('sans dépense la roue est vide et la part payée vaut zéro', () {
    final vWheel = yearWheelOf(const [], 2026, DateTime(2026, 6, 1));

    expect(vWheel.isEmpty, isTrue);
    expect(vWheel.paidFraction, 0);
  });

  test('une autre année est entièrement payée ou entièrement à venir', () {
    final vExpenses = [_expense(2, 10000)];

    expect(yearWheelOf(vExpenses, 2025, DateTime(2026, 6, 1)).comingCents, 0);
    expect(yearWheelOf(vExpenses, 2027, DateTime(2026, 6, 1)).paidCents, 0);
  });
}
