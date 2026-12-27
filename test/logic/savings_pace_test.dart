import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/cash_flow.dart';
import 'package:jalon/logic/savings.dart';
import 'package:jalon/logic/savings_pace.dart';

CashFlowMonth _month(int pMonth, int pSaved) => CashFlowMonth(
  month: DateTime(2026, pMonth),
  incomeCents: 200000,
  spentCents: 150000,
  savedCents: pSaved,
);

SavingsGoal _goal({DateTime? pAuto, int pSaved = 10000, int pTarget = 100000}) => SavingsGoal(
  id: 'g1',
  name: 'Réserve test',
  targetCents: pTarget,
  savedCents: pSaved,
  monthlyCents: 5000,
  autoFrom: pAuto,
);

void main() {
  final vFlow = [_month(9, 9000), _month(10, 5000), _month(11, 7000)];

  test('un objectif manuel ne reçoit rien de détecté', () {
    expect(autoSavedCents(_goal(), vFlow), 0);
    expect(effectiveSavedCents(_goal(), vFlow), 10000);
  });

  test('un objectif automatique reçoit l\'épargne détectée depuis son mois de départ', () {
    final vGoal = _goal(pAuto: DateTime(2026, 10, 15));

    expect(autoSavedCents(vGoal, vFlow), 12000);
    expect(effectiveSavedCents(vGoal, vFlow), 22000);
    expect(withDetected(vGoal, vFlow).savedCents, 22000);
    expect(withDetected(vGoal, vFlow).autoFrom, vGoal.autoFrom);
  });

  test('l\'épargne détectée ne peut pas être négative', () {
    expect(autoSavedCents(_goal(pAuto: DateTime(2026, 9)), [_month(9, -5000)]), 0);
  });

  test('le feu d\'un mois suit le prévu', () {
    expect(savingsLight(5000, 5000), SavingsLight.good);
    expect(savingsLight(2500, 5000), SavingsLight.watch);
    expect(savingsLight(2499, 5000), SavingsLight.bad);
    expect(savingsLight(1, 0), SavingsLight.good);
    expect(savingsLight(0, 0), SavingsLight.bad);
  });

  test('la projection suit le rythme réel, sans rythme elle ne bouge pas', () {
    expect(projectedCents(10000, 7000, 12), 94000);
    expect(projectedCents(10000, 0, 12), 10000);
    expect(projectedCents(10000, -500, 12), 10000);
  });

  test('le mois d\'arrivée au rythme réel', () {
    final vNow = DateTime(2026, 12, 20);

    expect(reachMonthAtPace(_goal(), 30000, vNow), DateTime(2027, 3));
    expect(reachMonthAtPace(_goal(), 0, vNow), isNull);
    expect(reachMonthAtPace(_goal(pSaved: 100000), 0, vNow), DateTime(2026, 12));
  });

  test('l\'objectif garde son départ automatique en JSON', () {
    final vBack = SavingsGoal.fromJson(_goal(pAuto: DateTime(2026, 10)).toJson())!;

    expect(vBack.autoFrom, DateTime(2026, 10));
    expect(SavingsGoal.fromJson(_goal().toJson())!.autoFrom, isNull);
    expect(vBack.copyWith(clearAuto: true).autoFrom, isNull);
    expect(vBack.copyWith(name: 'Autre').autoFrom, DateTime(2026, 10));
  });
}
