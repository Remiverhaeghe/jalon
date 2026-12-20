import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/agenda.dart';
import 'package:jalon/logic/budget_alert.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/home_status.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/statement_categories.dart';
import 'package:jalon/logic/statement_indicators.dart';

import '../support/fakes.dart';

DueEvent _event(int pDays, {DueKind pKind = DueKind.renewal}) => DueEvent(
  item: JalonItem(id: 'e$pDays', family: DueFamily.subscription, name: 'Test $pDays'),
  kind: pKind,
  date: DateTime(fixedNow.year, fixedNow.month, fixedNow.day + pDays),
);

StatusTile _tile(List<StatusTile> pTiles, StatusKind pKind) =>
    pTiles.firstWhere((pTile) => pTile.kind == pKind);

void main() {
  test('sans rien à signaler, tout est vert et les papiers absents sans suivi', () {
    final vTiles = homeStatus([_event(30)], fixedNow);

    expect(vTiles.map((pTile) => pTile.kind), [
      StatusKind.urgent,
      StatusKind.budget,
      StatusKind.warranties,
    ]);
    expect(overallLevel(vTiles), IndicatorLevel.good);
  });

  test('les urgences se comptent : orange jusqu\'à deux, rouge au-delà', () {
    expect(
      _tile(homeStatus([_event(1), _event(2)], fixedNow), StatusKind.urgent).level,
      IndicatorLevel.warn,
    );
    final vMany = homeStatus([_event(0), _event(1), _event(2)], fixedNow);

    expect(_tile(vMany, StatusKind.urgent).level, IndicatorLevel.bad);
    expect(_tile(vMany, StatusKind.urgent).count, 3);
    expect(overallLevel(vMany), IndicatorLevel.bad);
  });

  test('budget : orange près du plafond, rouge une fois dépassé', () {
    BudgetAlerts alerts(int pSpent) => BudgetAlerts(
      month: DateTime(2026, 11),
      alerts: [
        BudgetAlert(category: StatementCategory.leisure, spentCents: pSpent, limitCents: 10000),
      ],
    );

    expect(
      _tile(homeStatus(const [], fixedNow, pBudget: alerts(8500)), StatusKind.budget).level,
      IndicatorLevel.warn,
    );
    expect(
      _tile(homeStatus(const [], fixedNow, pBudget: alerts(10000)), StatusKind.budget).level,
      IndicatorLevel.bad,
    );
  });

  test('papiers en retard et fins de garantie proches', () {
    final vTiles = homeStatus(
      [_event(40, pKind: DueKind.expiry), _event(200, pKind: DueKind.expiry)],
      fixedNow,
      pLatePapers: 4,
    );

    expect(_tile(vTiles, StatusKind.papers).level, IndicatorLevel.bad);
    expect(_tile(vTiles, StatusKind.warranties).count, 1);
    expect(_tile(vTiles, StatusKind.warranties).level, IndicatorLevel.warn);
  });
}
