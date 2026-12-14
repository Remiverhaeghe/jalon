import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/savings.dart';

void main() {
  const vGoal = SavingsGoal(
    id: 'g',
    name: 'Réserve test',
    targetCents: 100000,
    savedCents: 40000,
    monthlyCents: 15000,
  );

  test('le mois d\'atteinte vient du reste divisé par le rythme, arrondi au-dessus', () {
    expect(vGoal.leftCents, 60000);
    expect(vGoal.monthsLeft, 4);
    expect(vGoal.reachMonth(DateTime(2026, 12, 6)), DateTime(2027, 4));
    expect(vGoal.ratio, closeTo(0.4, 0.001));
  });

  test('sans rythme, pas de date ; atteint, zéro mois', () {
    expect(vGoal.copyWith(monthlyCents: 0).monthsLeft, isNull);
    expect(vGoal.copyWith(monthlyCents: 0).reachMonth(DateTime(2026, 12)), isNull);
    final vDone = vGoal.copyWith(savedCents: 120000);
    expect(vDone.reached, isTrue);
    expect(vDone.monthsLeft, 0);
    expect(vDone.ratio, 1);
  });

  test('les objectifs se relisent et ignorent les lignes abîmées', () {
    final vJson = goalsToJson([vGoal]);

    expect(goalsFromJson(vJson).single.name, 'Réserve test');
    expect(
      goalsFromJson([
        ...vJson,
        'x',
        {'id': 'h', 'name': 'a', 'target': 0},
      ]).length,
      1,
    );
    expect(goalsFromJson(null), isEmpty);
  });
}
