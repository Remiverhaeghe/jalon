import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/month_cap.dart';
import 'package:jalon/logic/savings.dart';
import 'package:jalon/logic/statement.dart';

StatementLine _line(int pDay, String pLabel, int pCents) =>
    StatementLine(date: DateTime(2026, 12, pDay), label: pLabel, cents: pCents);

void main() {
  test('le cap est le reste du mois divisé par les jours restants', () {
    final vCap = monthCapOf([
      _line(1, 'VIREMENT SALAIRE TEST', 200000),
      _line(5, 'MARCHE TEST', -50000),
    ], DateTime(2026, 12, 10));

    expect(vCap!.daysLeft, 21);
    expect(vCap.perDayCents, 7143);
    expect(vCap.light, CapLight.good);
  });

  test('le feu passe à l\'orange sous 10 € par jour et au rouge sous zéro', () {
    final vWatch = monthCapOf([
      _line(1, 'VIREMENT SALAIRE TEST', 65000),
      _line(5, 'MARCHE TEST', -50000),
    ], DateTime(2026, 12, 10));
    final vBad = monthCapOf([
      _line(1, 'VIREMENT SALAIRE TEST', 20000),
      _line(5, 'MARCHE TEST', -50000),
    ], DateTime(2026, 12, 10));

    expect(vWatch!.light, CapLight.watch);
    expect(vBad!.light, CapLight.bad);
  });

  test('sans opération du mois ou le dernier jour, pas de cap', () {
    expect(monthCapOf(const [], DateTime(2026, 12, 10)), isNull);
    expect(monthCapOf([_line(1, 'MARCHE TEST', -500)], DateTime(2026, 12, 31)), isNull);
  });

  test('le cap se range en JSON, se relit et ne vaut que pour son mois', () {
    final vCap = MonthCap(month: DateTime(2026, 12), perDayCents: 4200, daysLeft: 9);
    final vBack = MonthCap.fromJson(vCap.toJson())!;

    expect(vBack.perDayCents, 4200);
    expect(vBack.daysLeft, 9);
    expect(currentCap(vBack, DateTime(2026, 12, 20)), isNotNull);
    expect(currentCap(vBack, DateTime(2027, 1, 2)), isNull);
    expect(currentCap(null, DateTime(2026, 12, 20)), isNull);
  });

  test('un JSON abîmé ne donne pas de cap', () {
    expect(MonthCap.fromJson(null), isNull);
    expect(MonthCap.fromJson({'m': '2026-13', 'p': 1, 'd': 1}), isNull);
    expect(MonthCap.fromJson({'m': 'x', 'p': 1, 'd': 1}), isNull);
    expect(MonthCap.fromJson({'m': '2026-12', 'p': 'a', 'd': 1}), isNull);
  });

  test('la réserve d\'épargne baisse le cap, sans compter ce qui est déjà parti', () {
    final vLines = [_line(1, 'SALAIRE ENTREPRISE TEST', 300000), _line(5, 'MARCHE TEST', -50000)];
    final vNow = DateTime(2026, 12, 10);
    final vBase = monthCapOf(vLines, vNow)!;
    const vGoal = SavingsGoal(
      id: 'g',
      name: 'Vacances test',
      targetCents: 500000,
      monthlyCents: 30000,
    );

    final vReserve = capReserveCents(const [vGoal], vLines, vNow);
    final vReduced = monthCapOf(vLines, vNow, pReserveCents: vReserve)!;

    expect(vReserve, 30000);
    expect(vReduced.perDayCents, lessThan(vBase.perDayCents));
    expect(
      capReserveCents(
        const [vGoal],
        [...vLines, _line(6, 'VIREMENT EPARGNE LIVRET A', -20000)],
        vNow,
      ),
      lessThan(30000),
    );
    expect(
      capReserveCents(
        const [
          SavingsGoal(
            id: 'f',
            name: 'Fini test',
            targetCents: 100,
            savedCents: 100,
            monthlyCents: 5000,
          ),
        ],
        vLines,
        vNow,
      ),
      0,
    );
  });
}
