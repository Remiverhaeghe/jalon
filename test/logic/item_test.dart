import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';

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
}
