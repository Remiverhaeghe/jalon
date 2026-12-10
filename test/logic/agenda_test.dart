import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/agenda.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';

JalonItem _sub(
  String pName,
  DateTime? pRenewal, {
  BillingPeriod pPeriod = BillingPeriod.monthly,
  int? pNotice,
  bool pStopped = false,
}) => JalonItem(
  id: pName,
  family: DueFamily.subscription,
  name: pName,
  amountCents: 1000,
  period: pPeriod,
  renewal: pRenewal,
  noticeDays: pNotice,
  stopped: pStopped,
);

void main() {
  final vNow = DateTime(2026, 12, 6, 19, 30);

  group('addMonths', () {
    test('un mois plus tard, même jour', () {
      expect(addMonths(DateTime(2026, 12, 6), 1), DateTime(2027, 1, 6));
    });

    test('le 31 janvier tombe fin février', () {
      expect(addMonths(DateTime(2027, 1, 31), 1), DateTime(2027, 2, 28));
      expect(addMonths(DateTime(2028, 1, 31), 1), DateTime(2028, 2, 29));
    });

    test('douze mois font un an', () {
      expect(addMonths(DateTime(2026, 3, 15), 12), DateTime(2027, 3, 15));
    });
  });

  group('nextRenewal', () {
    test('sans date ou sans rythme, rien', () {
      expect(nextRenewal(_sub('a', null), vNow), isNull);
      expect(
        nextRenewal(const JalonItem(id: 'b', family: DueFamily.subscription, name: 'b'), vNow),
        isNull,
      );
    });

    test('une date à venir reste telle quelle, aujourd\'hui compris', () {
      expect(nextRenewal(_sub('a', DateTime(2026, 12, 12)), vNow), DateTime(2026, 12, 12));
      expect(nextRenewal(_sub('a', DateTime(2026, 12, 6)), vNow), DateTime(2026, 12, 6));
    });

    test('un renouvellement passé se reconduit au rythme des paiements', () {
      expect(nextRenewal(_sub('a', DateTime(2026, 9, 20)), vNow), DateTime(2026, 12, 20));
      expect(
        nextRenewal(_sub('a', DateTime(2025, 11, 1), pPeriod: BillingPeriod.yearly), vNow),
        DateTime(2027, 11, 1),
      );
      expect(
        nextRenewal(_sub('a', DateTime(2026, 8, 10), pPeriod: BillingPeriod.quarterly), vNow),
        DateTime(2027, 2, 10),
      );
    });

    test('un 31 ne dérive pas après un mois court', () {
      expect(
        nextRenewal(_sub('a', DateTime(2027, 1, 31)), DateTime(2027, 3, 1)),
        DateTime(2027, 3, 31),
      );
    });
  });

  group('dueEvents', () {
    test('renouvellement et fin de préavis, du plus proche au plus lointain', () {
      final vEvents = dueEvents([_sub('Assurance', DateTime(2027, 1, 15), pNotice: 30)], vNow);

      expect(vEvents.map((pEvent) => pEvent.kind), [DueKind.notice, DueKind.renewal]);
      expect(vEvents.first.date, DateTime(2026, 12, 16));
      expect(vEvents.last.date, DateTime(2027, 1, 15));
    });

    test('un préavis déjà dépassé ne donne plus d\'échéance', () {
      final vEvents = dueEvents([_sub('Assurance', DateTime(2026, 12, 20), pNotice: 30)], vNow);

      expect(vEvents.map((pEvent) => pEvent.kind), [DueKind.renewal]);
    });

    test('un préavis qui tombe aujourd\'hui compte encore', () {
      final vEvents = dueEvents([_sub('Assurance', DateTime(2027, 1, 5), pNotice: 30)], vNow);

      expect(vEvents.first.kind, DueKind.notice);
      expect(vEvents.first.date, DateTime(2026, 12, 6));
    });

    test('les éléments arrêtés, sans date ou d\'une autre famille sont écartés', () {
      final vEvents = dueEvents([
        _sub('Résilié', DateTime(2026, 12, 12), pStopped: true),
        _sub('Sans date', null),
        const JalonItem(id: 'e', family: DueFamily.upkeep, name: 'Chaudière'),
      ], vNow);

      expect(vEvents, isEmpty);
    });

    test(
      'à date égale, les renouvellements passent avant les préavis, puis l\'ordre alphabétique',
      () {
        final vEvents = dueEvents([
          _sub('B', DateTime(2026, 12, 20)),
          _sub('A', DateTime(2026, 12, 20)),
          _sub('C', DateTime(2027, 1, 19), pNotice: 30),
        ], vNow);

        expect(vEvents.map((pEvent) => '${pEvent.item.name}-${pEvent.kind.name}'), [
          'A-renewal',
          'B-renewal',
          'C-notice',
          'C-renewal',
        ]);
      },
    );
  });

  group('entretien', () {
    JalonItem upkeep({List<DoneEntry>? pHistory, int? pMonths = 12, bool pStopped = false}) =>
        JalonItem(
          id: 'u',
          family: DueFamily.upkeep,
          name: 'Chaudière',
          everyMonths: pMonths,
          history: pHistory ?? [DoneEntry(date: DateTime(2026, 3, 31))],
          stopped: pStopped,
        );

    test('le prochain passage est le dernier plus la périodicité', () {
      expect(nextMaintenance(upkeep()), DateTime(2027, 3, 31));
      expect(nextMaintenance(upkeep(pMonths: 6)), DateTime(2026, 9, 30));
    });

    test('sans passage noté ou sans rythme, rien n\'est dû', () {
      expect(nextMaintenance(upkeep(pHistory: const [])), isNull);
      expect(nextMaintenance(upkeep(pMonths: null)), isNull);
      expect(dueEvents([upkeep(pHistory: const [])], vNow), isEmpty);
    });

    test('le dernier passage est le plus récent de l\'historique', () {
      final vItem = upkeep(
        pHistory: [
          DoneEntry(date: DateTime(2025, 1, 1), km: 10000),
          DoneEntry(date: DateTime(2026, 1, 1)),
        ],
      );

      expect(vItem.lastDone, DateTime(2026, 1, 1));
      expect(vItem.lastKm, 10000);
      expect(upkeep(pHistory: const []).lastKm, isNull);
    });

    test('un entretien en retard reste dans les échéances et passe en tête', () {
      final vLate = upkeep(pHistory: [DoneEntry(date: DateTime(2025, 11, 1))]);
      final vEvents = dueEvents([_sub('Abo', DateTime(2026, 12, 10)), vLate], vNow);

      expect(vEvents.first.kind, DueKind.maintenance);
      expect(vEvents.first.date, DateTime(2026, 11, 1));
    });

    test('un entretien mis de côté ne donne rien', () {
      expect(dueEvents([upkeep(pStopped: true)], vNow), isEmpty);
    });
  });

  group('garantie', () {
    JalonItem warranty({int? pMonths = 24, DateTime? pBought, bool pStopped = false}) => JalonItem(
      id: 'w',
      family: DueFamily.warranty,
      name: 'Four',
      purchased: pBought ?? DateTime(2025, 1, 31),
      warrantyMonths: pMonths,
      stopped: pStopped,
    );

    test('la fin de garantie est l\'achat plus la durée, ramenée à la fin du mois', () {
      expect(warrantyEnd(warranty()), DateTime(2027, 1, 31));
      expect(warrantyEnd(warranty(pMonths: 1)), DateTime(2025, 2, 28));
      expect(warrantyEnd(warranty(pMonths: null)), isNull);
    });

    test('une garantie en cours donne sa fin, une garantie finie ne donne plus rien', () {
      final vEvents = dueEvents([warranty()], vNow);

      expect(vEvents.single.kind, DueKind.expiry);
      expect(vEvents.single.date, DateTime(2027, 1, 31));
      expect(dueEvents([warranty(pMonths: 12)], vNow), isEmpty);
    });

    test('la garantie qui finit aujourd\'hui compte encore', () {
      final vEnds = warranty(pBought: DateTime(2024, 12, 6));

      expect(dueEvents([vEnds], vNow).single.date, DateTime(2026, 12, 6));
    });

    test('une garantie mise de côté ne donne rien', () {
      expect(dueEvents([warranty(pStopped: true)], vNow), isEmpty);
    });
  });

  group('suspension', () {
    test('un abonnement suspendu ne renouvelle qu\'à partir du jour de reprise', () {
      final vItem = _sub(
        'Abo',
        DateTime(2026, 12, 20),
      ).copyWith(pausedUntil: DateTime(2027, 1, 25));

      final vEvents = dueEvents([vItem], vNow);

      expect(vEvents.single.date, DateTime(2027, 2, 20));
    });

    test('une suspension finie ne change plus rien', () {
      final vItem = _sub(
        'Abo',
        DateTime(2026, 12, 20),
      ).copyWith(pausedUntil: DateTime(2026, 12, 1));

      expect(dueEvents([vItem], vNow).single.date, DateTime(2026, 12, 20));
    });
  });

  group('prioritizedEvents', () {
    final vNow = DateTime(2026, 12, 6, 10);

    test('une fin de préavis proche passe devant une échéance plus tôt', () {
      final vEarly = JalonItem(
        id: 'e',
        family: DueFamily.subscription,
        name: 'Proche',
        amountCents: 500,
        period: BillingPeriod.monthly,
        renewal: DateTime(2026, 12, 8),
      );
      final vNotice = JalonItem(
        id: 'n',
        family: DueFamily.subscription,
        name: 'Préavis',
        amountCents: 900,
        period: BillingPeriod.yearly,
        renewal: DateTime(2026, 12, 20),
        noticeDays: 10,
      );

      final vOrdered = prioritizedEvents(dueEvents([vEarly, vNotice], vNow), vNow);

      expect(vOrdered.first.kind, DueKind.notice);
      expect(vOrdered.first.item.name, 'Préavis');
      expect(vOrdered.map((pEvent) => pEvent.date).toList().sublist(1), [
        DateTime(2026, 12, 8),
        DateTime(2026, 12, 20),
      ]);
    });

    test('un préavis lointain garde sa place par date', () {
      final vFar = JalonItem(
        id: 'f',
        family: DueFamily.subscription,
        name: 'Loin',
        amountCents: 900,
        period: BillingPeriod.yearly,
        renewal: DateTime(2027, 3, 1),
        noticeDays: 30,
      );
      final vSoon = JalonItem(
        id: 's',
        family: DueFamily.subscription,
        name: 'Bientôt',
        amountCents: 900,
        period: BillingPeriod.monthly,
        renewal: DateTime(2026, 12, 9),
      );
      final vEvents = dueEvents([vFar, vSoon], vNow);

      expect(prioritizedEvents(vEvents, vNow).map((pEvent) => pEvent.item.name).first, 'Bientôt');
    });
  });
}
