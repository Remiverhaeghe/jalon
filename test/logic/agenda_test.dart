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
}
