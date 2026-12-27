import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/agenda.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/reminders.dart';

DueEvent _event(DateTime pDate, {List<int> pRemind = const [14, 3], String pName = 'Fibre'}) =>
    DueEvent(
      item: JalonItem(id: pName, family: DueFamily.subscription, name: pName, remindDays: pRemind),
      kind: DueKind.renewal,
      date: pDate,
    );

void main() {
  final vNow = DateTime(2026, 12, 6, 19, 30);

  test('un rappel par délai choisi, à neuf heures', () {
    final vList = plannedReminders([_event(DateTime(2027, 1, 20))], vNow);

    expect(vList.map((pItem) => pItem.at), [DateTime(2027, 1, 6, 9), DateTime(2027, 1, 17, 9)]);
    expect(vList.map((pItem) => pItem.days), [14, 3]);
  });

  test('un rappel déjà passé n\'est pas posé', () {
    final vList = plannedReminders([_event(DateTime(2026, 12, 12))], vNow);

    expect(vList.map((pItem) => pItem.days), [3]);
    expect(vList.single.at, DateTime(2026, 12, 9, 9));
  });

  test('le jour même, plus rien à annoncer', () {
    expect(plannedReminders([_event(DateTime(2026, 12, 6))], vNow), isEmpty);
  });

  test('un délai répété ne donne qu\'un rappel', () {
    final vList = plannedReminders([
      _event(DateTime(2027, 1, 20), pRemind: const [3, 3]),
    ], vNow);

    expect(vList, hasLength(1));
  });

  test('les rappels de plusieurs échéances sont classés par heure', () {
    final vList = plannedReminders([
      _event(DateTime(2027, 2, 1), pRemind: const [3], pName: 'Tard'),
      _event(DateTime(2027, 1, 10), pRemind: const [3], pName: 'Tôt'),
    ], vNow);

    expect(vList.map((pItem) => pItem.event.item.name), ['Tôt', 'Tard']);
  });

  test('la liste est coupée au maximum demandé', () {
    final vList = plannedReminders(
      [
        _event(DateTime(2027, 1, 10), pRemind: const [3, 5, 7]),
      ],
      vNow,
      pMax: 2,
    );

    expect(vList, hasLength(2));
    expect(vList.first.days, 7);
  });

  test('l\'heure se règle', () {
    final vList = plannedReminders([_event(DateTime(2027, 1, 20))], vNow, pHour: 18);

    expect(vList.first.at.hour, 18);
  });

  group('groupReminders', () {
    PlannedReminder at(DateTime pAt, String pName) => PlannedReminder(
      at: pAt,
      event: _event(DateTime(2027, 1, 20), pName: pName),
      days: 3,
    );

    test('les rappels du même moment sont réunis, les autres restent seuls', () {
      final vGroups = groupReminders([
        at(DateTime(2027, 1, 5, 9), 'A'),
        at(DateTime(2027, 1, 5, 9), 'B'),
        at(DateTime(2027, 1, 5, 9), 'C'),
        at(DateTime(2027, 1, 6, 9), 'D'),
      ]);

      expect(vGroups, hasLength(2));
      expect(vGroups.first.reminders.map((pItem) => pItem.event.item.name), ['A', 'B', 'C']);
      expect(vGroups.first.isDigest, isTrue);
      expect(vGroups.last.isDigest, isFalse);
    });

    test('deux rappels au même moment ne font pas encore un récapitulatif', () {
      final vGroups = groupReminders([
        at(DateTime(2027, 1, 5, 9), 'A'),
        at(DateTime(2027, 1, 5, 9), 'B'),
      ]);

      expect(vGroups.single.reminders, hasLength(2));
      expect(vGroups.single.isDigest, isFalse);
      expect(digestFrom, 3);
    });

    test('sans rappel, aucun groupe', () {
      expect(groupReminders(const []), isEmpty);
    });
  });

  test('l\'heure propre à un élément passe avant l\'heure commune', () {
    final vEvent = DueEvent(
      item: const JalonItem(
        id: 'h',
        family: DueFamily.subscription,
        name: 'Heure',
        remindDays: [3],
        remindHour: 18,
      ),
      kind: DueKind.renewal,
      date: DateTime(2027, 1, 20),
    );

    expect(plannedReminders([vEvent], vNow).single.at, DateTime(2027, 1, 17, 18));
    expect(JalonItem.fromJson(vEvent.item.toJson())!.remindHour, 18);
  });

  test('l\'heure de la famille passe avant l\'heure générale, celle de l\'élément avant tout', () {
    final vList = plannedReminders(
      [
        _event(DateTime(2027, 1, 20), pRemind: const [3]),
      ],
      vNow,
      pHour: 9,
      pFamilyHours: const {DueFamily.subscription: 18},
    );

    expect(vList.single.at, DateTime(2027, 1, 17, 18));

    final vOwn = DueEvent(
      item: const JalonItem(
        id: 'x',
        family: DueFamily.subscription,
        name: 'X',
        remindDays: [3],
        remindHour: 7,
      ),
      kind: DueKind.renewal,
      date: DateTime(2027, 1, 20),
    );
    final vOther = plannedReminders([vOwn], vNow, pFamilyHours: const {DueFamily.subscription: 18});

    expect(vOther.single.at, DateTime(2027, 1, 17, 7));
  });

  test('un gros paiement prévient aussi trois jours avant, un petit non', () {
    JalonItem item(String pId, int pCents) => JalonItem(
      id: pId,
      family: DueFamily.subscription,
      name: pId,
      amountCents: pCents,
      remindDays: const [14],
    );
    DueEvent event(JalonItem pItem) =>
        DueEvent(item: pItem, kind: DueKind.renewal, date: DateTime(2027, 1, 20));

    final vBig = plannedReminders([event(item('gros', 30000))], vNow, pBigCents: 20000);
    final vSmall = plannedReminders([event(item('petit', 1000))], vNow, pBigCents: 20000);
    final vOff = plannedReminders([event(item('gros', 30000))], vNow);

    expect(vBig.map((pOne) => pOne.days).toList()..sort(), [3, 14]);
    expect(vSmall.map((pOne) => pOne.days), [14]);
    expect(vOff.map((pOne) => pOne.days), [14]);
  });
}
