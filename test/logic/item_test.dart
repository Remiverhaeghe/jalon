import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';

import '../support/fakes.dart';

void main() {
  final vFull = JalonItem(
    id: 'a1',
    family: DueFamily.subscription,
    name: 'Assurance auto',
    note: 'Contrat 2026',
    remindDays: const [30, 7],
    amountCents: 3840,
    period: BillingPeriod.monthly,
    renewal: DateTime(2027, 1, 15),
    noticeDays: 30,
  );

  group('JSON', () {
    test('un élément complet revient identique', () {
      final vBack = JalonItem.fromJson(vFull.toJson())!;

      expect(vBack.id, 'a1');
      expect(vBack.family, DueFamily.subscription);
      expect(vBack.name, 'Assurance auto');
      expect(vBack.note, 'Contrat 2026');
      expect(vBack.stopped, isFalse);
      expect(vBack.remindDays, [30, 7]);
      expect(vBack.amountCents, 3840);
      expect(vBack.period, BillingPeriod.monthly);
      expect(vBack.renewal, DateTime(2027, 1, 15));
      expect(vBack.noticeDays, 30);
    });

    test('les champs vides ne s\'écrivent pas', () {
      const vMinimal = JalonItem(id: 'b', family: DueFamily.warranty, name: 'Lave-linge');

      expect(vMinimal.toJson(), {
        'id': 'b',
        'family': 'warranty',
        'name': 'Lave-linge',
        'remind': [14, 3],
      });
    });

    test('un élément arrêté le reste après relecture', () {
      final vBack = JalonItem.fromJson(vFull.copyWith(stopped: true).toJson())!;

      expect(vBack.stopped, isTrue);
    });

    test('une entrée inutilisable est écartée', () {
      expect(JalonItem.fromJson('texte'), isNull);
      expect(JalonItem.fromJson(<String, Object?>{'name': 'x', 'family': 'upkeep'}), isNull);
      expect(JalonItem.fromJson(<String, Object?>{'id': 'x', 'family': 'upkeep'}), isNull);
      expect(
        JalonItem.fromJson(<String, Object?>{'id': 'x', 'name': 'x', 'family': 'inconnue'}),
        isNull,
      );
    });

    test('des champs abîmés reprennent leur valeur de départ', () {
      final vBack = JalonItem.fromJson(<String, Object?>{
        'id': 'x',
        'name': 'Fibre',
        'family': 'subscription',
        'note': 3,
        'remind': 'souvent',
        'amount': '29,99',
        'period': 'jamais',
        'renewal': '12/12/2026',
        'notice': 'beaucoup',
      })!;

      expect(vBack.note, '');
      expect(vBack.remindDays, JalonItem.defaultRemindDays);
      expect(vBack.amountCents, isNull);
      expect(vBack.period, isNull);
      expect(vBack.renewal, isNull);
      expect(vBack.noticeDays, isNull);
    });

    test('les rappels qui ne sont pas des nombres sont ignorés', () {
      final vBack = JalonItem.fromJson(<String, Object?>{
        'id': 'x',
        'name': 'Fibre',
        'family': 'subscription',
        'remind': [14, 'trois', 3],
      })!;

      expect(vBack.remindDays, [14, 3]);
    });
  });

  group('dates', () {
    test('une date s\'écrit sur dix caractères', () {
      expect(dateToJson(DateTime(2026, 1, 5)), '2026-01-05');
    });

    test('une date écrite se relit, le reste donne null', () {
      expect(dateFromJson('2026-12-06'), DateTime(2026, 12, 6));
      expect(dateFromJson('6 décembre'), isNull);
      expect(dateFromJson(20261206), isNull);
      expect(dateFromJson(null), isNull);
    });
  });

  test('la périodicité donne son nombre de mois', () {
    expect(BillingPeriod.monthly.months, 1);
    expect(BillingPeriod.quarterly.months, 3);
    expect(BillingPeriod.yearly.months, 12);
  });

  group('entretien et garantie', () {
    test('un entretien avec son historique se relit à l\'identique', () {
      final vItem = JalonItem(
        id: 'u',
        family: DueFamily.upkeep,
        name: 'Vidange',
        everyMonths: 12,
        everyKm: 15000,
        history: [
          DoneEntry(date: DateTime(2025, 6, 1), costCents: 8950, km: 40000),
          DoneEntry(date: DateTime(2026, 6, 1)),
        ],
      );

      final vBack = JalonItem.fromJson(vItem.toJson())!;

      expect(vBack.everyMonths, 12);
      expect(vBack.everyKm, 15000);
      expect(vBack.history, hasLength(2));
      expect(vBack.history.first.costCents, 8950);
      expect(vBack.history.first.km, 40000);
      expect(vBack.history.last.costCents, isNull);
    });

    test('une garantie se relit à l\'identique', () {
      final vItem = JalonItem(
        id: 'w',
        family: DueFamily.warranty,
        name: 'Four',
        purchased: DateTime(2026, 1, 31),
        warrantyMonths: 24,
      );

      final vBack = JalonItem.fromJson(vItem.toJson())!;

      expect(vBack.purchased, DateTime(2026, 1, 31));
      expect(vBack.warrantyMonths, 24);
    });

    test('un historique abîmé est relu sans les entrées inutilisables', () {
      final vBack = JalonItem.fromJson({
        'id': 'u',
        'family': 'upkeep',
        'name': 'Vidange',
        'history': [
          {'date': '2026-06-01', 'cost': 'beaucoup', 'km': 1200},
          {'date': 'hier'},
          'n\'importe quoi',
        ],
      })!;

      expect(vBack.history, hasLength(1));
      expect(vBack.history.single.costCents, isNull);
      expect(vBack.history.single.km, 1200);
    });

    test('les rappels de départ d\'une garantie sont plus larges', () {
      expect(JalonItem.remindDaysFor(DueFamily.warranty), [30, 7]);
      expect(JalonItem.remindDaysFor(DueFamily.upkeep), [14, 3]);
      expect(JalonItem.remindDaysFor(DueFamily.subscription), [14, 3]);
    });

    test('copyWith garde le reste quand on change l\'historique', () {
      const vItem = JalonItem(id: 'u', family: DueFamily.upkeep, name: 'Vidange', everyMonths: 12);

      final vNext = vItem.copyWith(history: [DoneEntry(date: DateTime(2026, 1, 1))]);

      expect(vNext.everyMonths, 12);
      expect(vNext.history, hasLength(1));
      expect(vItem.history, isEmpty);
    });
  });

  group('suspension et rappels saisis', () {
    test('un abonnement est suspendu jusqu\'au jour de reprise exclu', () {
      final vItem = sampleSubscription().copyWith(pausedUntil: DateTime(2026, 12, 20));

      expect(vItem.isPaused(DateTime(2026, 12, 19, 23)), isTrue);
      expect(vItem.isPaused(DateTime(2026, 12, 20)), isFalse);
      expect(sampleSubscription().isPaused(DateTime(2026, 12, 6)), isFalse);
    });

    test('le report des rappels se relit, dure jusqu\'au jour compris et s\'enlève', () {
      final vItem = sampleSubscription().copyWith(snoozedUntil: DateTime(2026, 12, 8));

      expect(JalonItem.fromJson(vItem.toJson())!.snoozedUntil, DateTime(2026, 12, 8));
      expect(vItem.isSnoozed(DateTime(2026, 12, 7, 23)), isTrue);
      expect(vItem.isSnoozed(DateTime(2026, 12, 8, 12)), isTrue);
      expect(vItem.isSnoozed(DateTime(2026, 12, 9)), isFalse);
      expect(vItem.copyWith(stopped: true).snoozedUntil, DateTime(2026, 12, 8));
      expect(vItem.copyWith(clearSnooze: true).snoozedUntil, isNull);
      expect(sampleSubscription().isSnoozed(DateTime(2026, 12, 6)), isFalse);
    });

    test('la suspension se relit, et clearPause l\'enlève', () {
      final vItem = sampleSubscription().copyWith(pausedUntil: DateTime(2027, 1, 6));

      expect(JalonItem.fromJson(vItem.toJson())!.pausedUntil, DateTime(2027, 1, 6));
      expect(vItem.copyWith(stopped: true).pausedUntil, DateTime(2027, 1, 6));
      expect(vItem.copyWith(clearPause: true).pausedUntil, isNull);
    });

    test('parseRemindDays trie du plus loin au plus près et écarte les doublons', () {
      expect(parseRemindDays('3, 14'), [14, 3]);
      expect(parseRemindDays('30 7 7 1'), [30, 7, 1]);
      expect(parseRemindDays('0;5'), [5, 0]);
    });

    test('parseRemindDays refuse le vide, le texte et les valeurs hors limites', () {
      expect(parseRemindDays(''), isNull);
      expect(parseRemindDays('  , '), isNull);
      expect(parseRemindDays('3, abc'), isNull);
      expect(parseRemindDays('-1'), isNull);
      expect(parseRemindDays('366'), isNull);
    });
  });

  group('changements de prix', () {
    test('un changement de prix revient identique et donne son écart', () {
      final vItem = vFull.copyWith(
        amountCents: 4040,
        priceChanges: [PriceChange(date: DateTime(2026, 12, 6), fromCents: 3840, toCents: 4040)],
      );

      final vBack = JalonItem.fromJson(vItem.toJson())!;

      expect(vBack.amountCents, 4040);
      expect(vBack.priceChanges.single.deltaCents, 200);
      expect(vBack.priceChanges.single.date, DateTime(2026, 12, 6));
    });

    test('une entrée de prix abîmée est ignorée, sans perdre l\'élément', () {
      final vJson = vFull.toJson()
        ..['priceChanges'] = [
          {'date': 'nimporte', 'from': 1, 'to': 2},
          {'date': '2026-12-06', 'from': 100, 'to': 150},
          'texte',
        ];

      final vBack = JalonItem.fromJson(vJson)!;

      expect(vBack.priceChanges, hasLength(1));
      expect(vBack.priceChanges.single.toCents, 150);
    });

    test('sans changement, rien n\'est écrit dans le JSON', () {
      expect(vFull.toJson().containsKey('priceChanges'), isFalse);
    });
  });

  test('le numéro de contrat et l\'interlocuteur se rangent et se relisent', () {
    const vItem = JalonItem(
      id: 'c',
      family: DueFamily.subscription,
      name: 'Contrat test',
      reference: 'ABC-123',
      contact: 'Service client, 0102030405',
    );

    final vBack = JalonItem.fromJson(vItem.toJson())!;

    expect(vBack.reference, 'ABC-123');
    expect(vBack.contact, 'Service client, 0102030405');
    expect(vBack.copyWith(stopped: true).reference, 'ABC-123');
    expect(
      const JalonItem(
        id: 'x',
        family: DueFamily.upkeep,
        name: 'N',
      ).toJson().containsKey('reference'),
      isFalse,
    );
  });
}
