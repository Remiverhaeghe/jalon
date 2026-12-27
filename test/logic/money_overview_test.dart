import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/money_overview.dart';
import 'package:jalon/logic/month_cap.dart';

MonthCap _cap(int pPerDay) => MonthCap(month: DateTime(2026, 12), perDayCents: pPerDay, daysLeft: 10);

MoneyOverview _overview({
  MonthCap? cap,
  int net = 100000,
  int debt = 0,
  int goal = 0,
}) => MoneyOverview(cap: cap, netCents: net, debtCents: debt, goalCents: goal);

void main() {
  test('tout au vert : aucun point à regarder', () {
    final vOne = _overview(cap: _cap(4000));

    expect(vOne.overall, MoneyLight.good);
    expect(vOne.pointsToWatch, 0);
    expect(vOne.capLight, MoneyLight.good);
  });

  test('sans cap, la rubrique est absente', () {
    final vOne = _overview();

    expect(vOne.capLight, isNull);
    expect(vOne.lights.length, 2);
  });

  test('le cap orange ou rouge pèse sur le feu global', () {
    expect(_overview(cap: _cap(500)).overall, MoneyLight.watch);
    expect(_overview(cap: _cap(-100)).overall, MoneyLight.bad);
    expect(_overview(cap: _cap(-100)).capLight, MoneyLight.bad);
    expect(_overview(cap: _cap(500)).capLight, MoneyLight.watch);
  });

  test('un patrimoine négatif est rouge, des crédits lourds sont orange', () {
    expect(_overview(net: -1).netLight, MoneyLight.bad);
    expect(_overview(net: 100000, debt: 150000).netLight, MoneyLight.watch);
    expect(_overview(net: 100000, debt: 50000).netLight, MoneyLight.good);
  });

  test('un objectif lointain est orange, sans objectif rien', () {
    expect(_overview(net: 10000, goal: 100000).goalLight, MoneyLight.watch);
    expect(_overview(net: 50000, goal: 100000).goalLight, MoneyLight.good);
    expect(_overview().goalLight, MoneyLight.good);
  });

  test('on compte les rubriques qui ne sont pas au vert', () {
    final vOne = _overview(cap: _cap(-100), net: 10000, goal: 100000);

    expect(vOne.pointsToWatch, 2);
    expect(vOne.overall, MoneyLight.bad);
  });
}
