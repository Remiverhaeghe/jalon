import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/agenda.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/sunday_summary.dart';

DueEvent event(String pId, DateTime pDate, {DueKind pKind = DueKind.renewal}) => DueEvent(
  item: JalonItem(id: pId, family: DueFamily.subscription, name: pId),
  kind: pKind,
  date: pDate,
);

void main() {
  // Vendredi 18 décembre 2026 : le prochain dimanche est le 20
  final vNow = DateTime(2026, 12, 18, 10);

  test('un résumé par dimanche qui a des échéances dans les 30 jours', () {
    final vList = sundaySummaries([
      event('a', DateTime(2026, 12, 25)),
      event('b', DateTime(2027, 1, 10)),
    ], vNow);

    expect(vList.first.at, DateTime(2026, 12, 20, 18));
    expect(vList.first.count, 2);
    expect(vList.first.first!.item.id, 'a');
    expect(vList.first.firstDays, 5);
    expect(vList.length, 4);
  });

  test('une échéance passée avant le dimanche n\'est pas comptée', () {
    final vList = sundaySummaries([event('a', DateTime(2026, 12, 19))], vNow);

    expect(vList, isEmpty);
  });

  test('l\'échéance au kilomètre et le hors fenêtre sont écartés', () {
    final vList = sundaySummaries([
      event('km', DateTime(2026, 12, 22), pKind: DueKind.mileage),
      event('loin', DateTime(2027, 6, 1)),
    ], vNow);

    expect(vList, isEmpty);
  });

  test('le dimanche même, avant l\'heure, compte ; après l\'heure, on passe au suivant', () {
    final vEvents = [event('a', DateTime(2026, 12, 27))];

    expect(
      sundaySummaries(vEvents, DateTime(2026, 12, 20, 9)).first.at,
      DateTime(2026, 12, 20, 18),
    );
    expect(
      sundaySummaries(vEvents, DateTime(2026, 12, 20, 19)).first.at,
      DateTime(2026, 12, 27, 18),
    );
  });

  test('des retards font un résumé même sans échéance', () {
    final vList = sundaySummaries(const [], vNow, pLateRents: 2, pLatePapers: 1);

    expect(vList.length, 4);
    expect(vList.first.count, 0);
    expect(vList.first.first, isNull);
    expect(vList.first.firstDays, isNull);
    expect(vList.first.lateRents, 2);
    expect(vList.first.latePapers, 1);
  });

  test('sans retard ni échéance, aucun résumé', () {
    expect(sundaySummaries(const [], vNow), isEmpty);
  });

  test('les retards s\'ajoutent au résumé des échéances', () {
    final vList = sundaySummaries([event('a', DateTime(2026, 12, 25))], vNow, pLateRents: 1);

    expect(vList.first.count, 1);
    expect(vList.first.lateRents, 1);
  });
}
