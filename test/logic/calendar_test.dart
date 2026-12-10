import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/agenda.dart';
import 'package:jalon/logic/calendar.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';

import '../support/fakes.dart';

void main() {
  group('monthGrid', () {
    test('décembre 2026 va du lundi 30 novembre au dimanche 3 janvier', () {
      final vDays = monthGrid(DateTime(2026, 12, 15));

      expect(vDays.first, DateTime(2026, 11, 30));
      expect(vDays.last, DateTime(2027, 1, 3));
      expect(vDays, hasLength(35));
      expect(vDays.first.weekday, DateTime.monday);
      expect(vDays.last.weekday, DateTime.sunday);
    });

    test('un février qui commence un lundi tient en quatre semaines', () {
      final vDays = monthGrid(DateTime(2027, 2));

      expect(vDays, hasLength(28));
      expect(vDays.first, DateTime(2027, 2));
    });

    test('un mois à cheval sur six semaines les affiche toutes', () {
      expect(monthGrid(DateTime(2026, 8)), hasLength(42));
    });
  });

  group('eventsBetween', () {
    test('un abonnement donne chacun de ses renouvellements dans la période', () {
      final vEvents = eventsBetween(
        [sampleSubscription()],
        DateTime(2026, 12, 1),
        DateTime(2027, 3, 31),
      );

      expect(vEvents.map((pEvent) => pEvent.date), [
        DateTime(2026, 12, 20),
        DateTime(2027, 1, 20),
        DateTime(2027, 2, 20),
        DateTime(2027, 3, 20),
      ]);
    });

    test('un abonnement ne donne rien avant son premier renouvellement', () {
      expect(
        eventsBetween([sampleSubscription()], DateTime(2026, 1, 1), DateTime(2026, 12, 19)),
        isEmpty,
      );
    });

    test(
      'la date limite du préavis tombe avant le renouvellement et peut sortir de la période',
      () {
        final vItem = sampleSubscription(pNoticeDays: 10);

        final vEvents = eventsBetween([vItem], DateTime(2026, 12, 1), DateTime(2026, 12, 12));

        expect(vEvents.single.kind, DueKind.notice);
        expect(vEvents.single.date, DateTime(2026, 12, 10));
      },
    );

    test('la période se lit par jours, bornes comprises, heures ignorées', () {
      final vEvents = eventsBetween(
        [sampleSubscription()],
        DateTime(2026, 12, 20, 23),
        DateTime(2026, 12, 20, 1),
      );

      expect(vEvents, hasLength(1));
    });

    test('la suspension écarte les renouvellements avant la reprise', () {
      final vItem = sampleSubscription().copyWith(pausedUntil: DateTime(2027, 1, 25));

      final vEvents = eventsBetween([vItem], DateTime(2026, 12, 1), DateTime(2027, 3, 31));

      expect(vEvents.map((pEvent) => pEvent.date), [DateTime(2027, 2, 20), DateTime(2027, 3, 20)]);
    });

    test('un abonnement arrêté, ou sans date ou rythme, ne donne rien', () {
      const vNoDate = JalonItem(id: 'n', family: DueFamily.subscription, name: 'Sans date');

      expect(
        eventsBetween(
          [sampleSubscription(pStopped: true), vNoDate],
          DateTime(2026, 1, 1),
          DateTime(2030, 1, 1),
        ),
        isEmpty,
      );
    });

    test(
      'un entretien et une garantie donnent leur seule date, quand elle est dans la période',
      () {
        final vItems = [sampleUpkeep(), sampleWarranty()];

        expect(
          eventsBetween(
            vItems,
            DateTime(2026, 12, 1),
            DateTime(2026, 12, 31),
          ).map((pEvent) => pEvent.kind),
          [DueKind.maintenance, DueKind.expiry],
        );
        expect(eventsBetween(vItems, DateTime(2027, 1, 1), DateTime(2027, 12, 31)), isEmpty);
      },
    );

    test('un entretien sans passage noté et une garantie sans durée ne donnent rien', () {
      const vUpkeep = JalonItem(id: 'u', family: DueFamily.upkeep, name: 'Vide', everyMonths: 12);
      final vWarranty = JalonItem(
        id: 'w',
        family: DueFamily.warranty,
        name: 'Vide',
        purchased: DateTime(2026),
      );

      expect(eventsBetween([vUpkeep, vWarranty], DateTime(2020), DateTime(2030)), isEmpty);
    });

    test('les échéances sont triées par date, puis par genre, puis par nom', () {
      final vEvents = eventsBetween(
        [
          sampleSubscription(pId: 'b', pName: 'Zèbre'),
          sampleSubscription(pId: 'c', pName: 'Abeille'),
        ],
        DateTime(2026, 12, 1),
        DateTime(2026, 12, 31),
      );

      expect(vEvents.map((pEvent) => pEvent.item.name), ['Abeille', 'Zèbre']);
    });
  });

  test('groupByDay range les échéances par jour, sans l\'heure', () {
    final vEvents = [
      DueEvent(item: sampleSubscription(), kind: DueKind.renewal, date: DateTime(2026, 12, 20)),
      DueEvent(item: sampleWarranty(), kind: DueKind.expiry, date: DateTime(2026, 12, 20, 14)),
      DueEvent(item: sampleUpkeep(), kind: DueKind.maintenance, date: DateTime(2026, 12, 21)),
    ];

    final vGroups = groupByDay(vEvents);

    expect(vGroups[DateTime(2026, 12, 20)], hasLength(2));
    expect(vGroups[DateTime(2026, 12, 21)], hasLength(1));
    expect(vGroups, hasLength(2));
  });

  test('dayOf coupe l\'heure', () {
    expect(dayOf(DateTime(2026, 12, 6, 23, 59)), DateTime(2026, 12, 6));
  });
}
