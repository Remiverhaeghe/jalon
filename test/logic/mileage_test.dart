import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/agenda.dart';
import 'package:jalon/logic/csv.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/reminders.dart';

import '../support/fakes.dart';

void main() {
  group('kilométrage', () {
    test('sans rythme en km ni relevé, rien à dire', () {
      expect(kmRemaining(sampleUpkeep()), isNull);
      expect(currentKm(sampleUpkeep()), isNull);
    });

    test('le dernier passage sert de kilométrage tant qu\'il n\'y a pas de relevé', () {
      final vItem = sampleUpkeep(pEveryKm: 10000);

      expect(currentKm(vItem), 40000);
      expect(kmRemaining(vItem), 10000);
    });

    test('le relevé du compteur compte, et le plus récent des deux l\'emporte', () {
      final vItem = sampleUpkeep(pEveryKm: 10000).copyWith(odometerKm: 49500);

      expect(kmRemaining(vItem), 500);
      expect(currentKm(vItem.copyWith(odometerKm: 30000)), 40000);
    });

    test('un relevé sans passage noté ne donne pas de reste', () {
      final vItem = JalonItem(
        id: 'k',
        family: sampleUpkeep().family,
        name: 'Voiture test',
        everyKm: 15000,
        odometerKm: 12000,
      );

      expect(kmRemaining(vItem), isNull);
    });

    test('sous 1 000 km restants, une échéance du jour apparaît', () {
      final vItem = sampleUpkeep(pEveryKm: 10000).copyWith(odometerKm: 49200);

      final vEvents = dueEvents([
        vItem,
      ], fixedNow).where((pEvent) => pEvent.kind == DueKind.mileage);

      expect(vEvents, hasLength(1));
      expect(vEvents.single.date, DateTime(2026, 12, 6));
    });

    test('loin des 1 000 km, pas d\'échéance au kilomètre', () {
      final vItem = sampleUpkeep(pEveryKm: 10000).copyWith(odometerKm: 45000);

      expect(
        dueEvents([vItem], fixedNow).where((pEvent) => pEvent.kind == DueKind.mileage),
        isEmpty,
      );
    });

    test('l\'échéance au kilomètre ne programme pas de rappel', () {
      final vItem = sampleUpkeep(pEveryKm: 10000).copyWith(odometerKm: 50500);

      final vPlanned = plannedReminders(dueEvents([vItem], fixedNow), fixedNow);

      expect(vPlanned.where((pReminder) => pReminder.event.kind == DueKind.mileage), isEmpty);
    });

    test('le relevé survit à l\'export JSON', () {
      final vItem = sampleUpkeep(
        pEveryKm: 10000,
      ).copyWith(odometerKm: 41000, odometerOn: DateTime(2026, 12, 1), proof: 'facture-1.jpg');

      final vBack = JalonItem.fromJson(vItem.toJson());

      expect(vBack?.odometerKm, 41000);
      expect(vBack?.odometerOn, DateTime(2026, 12, 1));
      expect(vBack?.proof, 'facture-1.jpg');
    });
  });

  group('csv', () {
    test('une ligne par élément, montants à la virgule', () {
      final vCsv = exportCsv([sampleSubscription(), sampleWarranty()]).split('\n');

      expect(vCsv.first, 'famille;nom;montant;rythme;echeance;arrete;note');
      expect(vCsv[1], startsWith('subscription;Streaming test;13,99;monthly;2026-12-20;non;'));
      expect(vCsv[2], startsWith('warranty;Lave-linge test;;12 mois;2026-12-20;non;'));
    });

    test('les cellules à risque sont protégées', () {
      expect(csvCell('a;b'), '"a;b"');
      expect(csvCell('dit "oui"'), '"dit ""oui"""');
      expect(csvCell('=SOMME(A1)'), "'=SOMME(A1)");
      expect(csvCell('simple'), 'simple');
    });
  });
}
