import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/budget_alert.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/logic/statement_watch.dart';

StatementLine _line(int pMonth, int pDay, String pLabel, int pCents) =>
    StatementLine(date: DateTime(2026, pMonth, pDay), label: pLabel, cents: pCents);

final _now = DateTime(2026, 12, 10);

List<StatementLine> _gym() => [
  _line(9, 5, 'PRLV Salle Sport Test', -3000),
  _line(10, 5, 'PRLV Salle Sport Test', -3000),
  _line(11, 5, 'PRLV Salle Sport Test', -3000),
];

void main() {
  test('sans ligne, rien à regarder', () {
    expect(watchAlerts(const [], _now), isEmpty);
  });

  test('un montant au moins triple de l\'habituel est repéré, pas un petit achat', () {
    final vFound = watchAlerts([
      _line(9, 8, 'CARTE Garage Test', -4000),
      _line(10, 8, 'CARTE Garage Test', -4000),
      _line(11, 8, 'CARTE Garage Test', -4000),
      _line(12, 8, 'CARTE Garage Test', -40000),
      _line(9, 9, 'CARTE Bar Test', -500),
      _line(10, 9, 'CARTE Bar Test', -500),
      _line(11, 9, 'CARTE Bar Test', -500),
      _line(12, 9, 'CARTE Bar Test', -2500),
    ], _now);

    expect(vFound.map((pOne) => pOne.kind), [WatchKind.unusual]);
    expect(vFound.single.cents, 40000);
  });

  test('un virement ou une épargne n\'est jamais hors de l\'ordinaire', () {
    expect(
      watchAlerts([
        _line(9, 8, 'VIR Livret A Test', -4000),
        _line(10, 8, 'VIR Livret A Test', -4000),
        _line(11, 8, 'VIR Livret A Test', -4000),
        _line(12, 8, 'VIR Livret A Test', -40000),
      ], _now),
      isEmpty,
    );
  });

  test('un prélèvement régulier passé deux fois dans le mois est un double', () {
    final vFound = watchAlerts([
      ..._gym(),
      _line(12, 5, 'PRLV Salle Sport Test', -3000),
      _line(12, 6, 'PRLV Salle Sport Test', -3000),
    ], _now);

    expect(vFound.single.kind, WatchKind.doubled);
    expect(vFound.single.cents, 3000);
  });

  test('un prix en hausse ce mois-ci est signalé avec l\'écart', () {
    final vFound = watchAlerts([..._gym(), _line(12, 5, 'PRLV Salle Sport Test', -3300)], _now);

    expect(vFound.single.kind, WatchKind.priceUp);
    expect(vFound.single.cents, 300);
  });

  test('un découvert à moins de cinq jours est signalé, plus loin non', () {
    final vLines = [
      ..._gym(),
      _line(12, 3, 'CARTE Carrefour Test', -1000),
      _line(9, 12, 'PRLV Loyer Test', -60000),
      _line(10, 12, 'PRLV Loyer Test', -60000),
      _line(11, 12, 'PRLV Loyer Test', -60000),
    ];
    final vSoon = watchAlerts(vLines, DateTime(2026, 12, 9), pBalanceCents: 20000);
    final vFar = watchAlerts(vLines, DateTime(2026, 12, 2), pBalanceCents: 20000);

    expect(vSoon.where((pOne) => pOne.kind == WatchKind.overdraft), hasLength(1));
    expect(vFar.where((pOne) => pOne.kind == WatchKind.overdraft), isEmpty);
    expect(
      watchAlerts(vLines, DateTime(2026, 12, 9)).where((pOne) => pOne.kind == WatchKind.overdraft),
      isEmpty,
    );
  });

  test('les alertes se relisent depuis le JSON, les entrées abîmées sont écartées', () {
    final vAlerts = BudgetAlerts(
      month: DateTime(2026, 12),
      alerts: const [],
      watch: const [WatchAlert(kind: WatchKind.priceUp, label: 'Test', cents: 300)],
    );
    final vBack = BudgetAlerts.fromJson(vAlerts.toJson());

    expect(vBack.watch.single.kind, WatchKind.priceUp);
    expect(vBack.watch.single.label, 'Test');
    expect(vBack.isEmpty, isFalse);
    expect(WatchAlert.fromJson('x'), isNull);
    expect(WatchAlert.fromJson({'k': 'inconnu', 'l': 'a', 'c': 1}), isNull);
    expect(WatchAlert.fromJson({'k': 'priceUp', 'l': 1, 'c': 1}), isNull);
  });
}
