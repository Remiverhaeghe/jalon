import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/agenda.dart';
import 'package:jalon/logic/budget_alert.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/home_status.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/statement_categories.dart';
import 'package:jalon/logic/statement_indicators.dart';
import 'package:jalon/logic/statement_watch.dart';
import 'package:jalon/logic/weekly_send.dart';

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

  test('budget : un repérage rend le repère orange, un découvert proche le rend rouge', () {
    BudgetAlerts watch(WatchKind pKind) => BudgetAlerts(
      month: DateTime(2026, 12),
      alerts: const [],
      watch: [WatchAlert(kind: pKind, label: 'Test', cents: 100)],
    );

    final vPrice = _tile(
      homeStatus(const [], fixedNow, pBudget: watch(WatchKind.priceUp)),
      StatusKind.budget,
    );
    final vOverdraft = _tile(
      homeStatus(const [], fixedNow, pBudget: watch(WatchKind.overdraft)),
      StatusKind.budget,
    );

    expect(vPrice.level, IndicatorLevel.warn);
    expect(vPrice.count, 1);
    expect(vOverdraft.level, IndicatorLevel.bad);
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

  group('repère de l\'envoi au PC', () {
    test('absent tant que l\'envoi n\'est pas prêt', () {
      expect(sendStatusOf(const WeeklySend(), fixedNow), isNull);
      expect(
        homeStatus([_event(30)], fixedNow).any((pTile) => pTile.kind == StatusKind.send),
        isFalse,
      );
    });

    test('vert à jour, orange en retard, rouge silencieux, avec les jours écoulés', () {
      WeeklySend sent(int pDaysAgo) => WeeklySend(
        enabled: true,
        publicKey: 'cle',
        lastSent: fixedNow.subtract(Duration(days: pDaysAgo)),
      );
      StatusTile tile(WeeklySend pSend) =>
          _tile(homeStatus([], fixedNow, pSend: sendStatusOf(pSend, fixedNow)), StatusKind.send);

      expect(tile(sent(2)).level, IndicatorLevel.good);
      expect(tile(sent(2)).count, 2);
      expect(tile(sent(10)).level, IndicatorLevel.warn);
      expect(tile(sent(30)).level, IndicatorLevel.bad);
      expect(tile(sent(30)).count, 30);
    });

    test('jamais envoyé : en retard, zéro jour ; la pire pastille donne le feu global', () {
      const vNever = WeeklySend(enabled: true, publicKey: 'cle');
      final vTiles = homeStatus([], fixedNow, pSend: sendStatusOf(vNever, fixedNow));

      expect(_tile(vTiles, StatusKind.send).count, 0);
      expect(overallLevel(vTiles), IndicatorLevel.warn);
    });
  });
}
