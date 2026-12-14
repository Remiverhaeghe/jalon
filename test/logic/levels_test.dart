import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/agenda.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/levels.dart';

DueEvent event(DateTime pDate, {DueKind kind = DueKind.renewal}) => DueEvent(
  item: const JalonItem(id: 'a', family: DueFamily.subscription, name: 'Test'),
  kind: kind,
  date: pDate,
);

void main() {
  final vNow = DateTime(2026, 12, 6, 10);

  test('un retard et les trois prochains jours sont urgents', () {
    expect(levelOf(event(DateTime(2026, 12, 1)), vNow), DueLevel.urgent);
    expect(levelOf(event(DateTime(2026, 12, 6)), vNow), DueLevel.urgent);
    expect(levelOf(event(DateTime(2026, 12, 9)), vNow), DueLevel.urgent);
  });

  test('jusqu\'à sept jours, c\'est la semaine ; au-delà, plus tard', () {
    expect(levelOf(event(DateTime(2026, 12, 10)), vNow), DueLevel.week);
    expect(levelOf(event(DateTime(2026, 12, 13)), vNow), DueLevel.week);
    expect(levelOf(event(DateTime(2026, 12, 14)), vNow), DueLevel.later);
  });

  test('une fin de préavis à sept jours est urgente', () {
    expect(levelOf(event(DateTime(2026, 12, 13), kind: DueKind.notice), vNow), DueLevel.urgent);
    expect(levelOf(event(DateTime(2026, 12, 14), kind: DueKind.notice), vNow), DueLevel.later);
  });

  test('le regroupement garde l\'ordre et écarte les niveaux vides', () {
    final vGroups = groupByLevel([
      event(DateTime(2026, 12, 7)),
      event(DateTime(2027, 2, 1)),
      event(DateTime(2026, 12, 8)),
    ], vNow);

    expect(vGroups.keys, [DueLevel.urgent, DueLevel.later]);
    expect(vGroups[DueLevel.urgent]!.map((pOne) => pOne.date.day), [7, 8]);
  });
}
