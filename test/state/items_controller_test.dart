import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/follow_up_reminders.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/proof_store.dart';
import 'package:jalon/storage/widget_store.dart';

import '../support/fakes.dart';

void main() {
  ItemsController build(MemoryItemStore pStore, {FakeScheduler? pScheduler}) =>
      ItemsController(pStore, scheduler: pScheduler, clock: () => fixedNow);

  test('load reprend les éléments rangés et reprogramme les rappels', () async {
    final vScheduler = FakeScheduler();
    final vItems = build(MemoryItemStore([sampleSubscription()]), pScheduler: vScheduler);

    await vItems.load();

    expect(vItems.items, hasLength(1));
    expect(vScheduler.calls, hasLength(1));
    expect(vScheduler.calls.single, isNotEmpty);
    expect(vScheduler.permissionAsked, 0);
  });

  test('load applique une promotion finie : nouveau prix et changement noté', () async {
    final vStore = MemoryItemStore([
      JalonItem(
        id: 'p',
        family: DueFamily.subscription,
        name: 'Box',
        amountCents: 1999,
        period: BillingPeriod.monthly,
        promoUntil: DateTime(2026, 12, 5),
        promoNextCents: 2999,
      ),
    ]);
    final vItems = build(vStore);

    await vItems.load();

    final vItem = vItems.byId('p')!;
    expect(vItem.amountCents, 2999);
    expect(vItem.promoUntil, isNull);
    expect(vItem.priceChanges.single.toCents, 2999);
    expect((await vStore.load()).single.amountCents, 2999);
  });

  test('load programme le résumé du dimanche avec les échéances des 30 jours', () async {
    final vScheduler = FakeScheduler();
    final vItems = build(MemoryItemStore([sampleSubscription()]), pScheduler: vScheduler);

    await vItems.load();

    final vSummary = vScheduler.summaryCalls.single.first;
    expect(vSummary.at, DateTime(2026, 12, 6, 18));
    expect(vSummary.count, 1);
    expect(vSummary.first!.item.id, 'a');
  });

  test('les retards de loyers et de papiers entrent dans le résumé du dimanche', () async {
    final vScheduler = FakeScheduler();
    final vItems = build(MemoryItemStore(), pScheduler: vScheduler);
    await vItems.load();
    expect(vScheduler.summaryCalls.last, isEmpty);

    await vItems.setSummaryAlerts(lateRents: 2, latePapers: 1);

    final vSummary = vScheduler.summaryCalls.last.first;
    expect(vSummary.lateRents, 2);
    expect(vSummary.latePapers, 1);
    expect(vSummary.count, 0);

    final vCalls = vScheduler.summaryCalls.length;
    await vItems.setSummaryAlerts(lateRents: 2, latePapers: 1);
    expect(vScheduler.summaryCalls.length, vCalls);
  });

  test('un élément dont les rappels sont reportés ne sonne pas avant le jour choisi', () async {
    final vScheduler = FakeScheduler();
    final vItem = sampleSubscription();
    final vItems = build(MemoryItemStore([vItem]), pScheduler: vScheduler);
    await vItems.load();
    final vBefore = vScheduler.calls.last.length;
    expect(vBefore, greaterThan(0));

    await vItems.save(vItem.copyWith(snoozedUntil: DateTime(2026, 12, 19)));

    final vAfter = vScheduler.calls.last;
    expect(vAfter.every((pReminder) => !pReminder.at.isBefore(DateTime(2026, 12, 19))), isTrue);
    expect(vAfter.length, lessThan(vBefore));
  });

  test(
    'reporter depuis une notification décale les rappels, un élément inconnu est ignoré',
    () async {
      final vItem = sampleSubscription();
      final vItems = build(MemoryItemStore([vItem]));
      await vItems.load();

      expect(await vItems.snoozeById('inconnu', 1), isFalse);
      expect(await vItems.snoozeById(vItem.id, 1), isTrue);

      final vSaved = vItems.allItems.single.snoozedUntil;
      expect(vSaved, DateTime(fixedNow.year, fixedNow.month, fixedNow.day + 1));
    },
  );

  test(
    'save ajoute puis remplace, et demande l\'accord aux notifications une seule fois',
    () async {
      final vStore = MemoryItemStore();
      final vScheduler = FakeScheduler();
      final vItems = build(vStore, pScheduler: vScheduler);
      await vItems.load();

      await vItems.save(sampleSubscription());
      await vItems.save(sampleSubscription(pName: 'Renommé'));
      await vItems.save(sampleSubscription(pId: 'b', pName: 'Autre'));

      expect(vItems.items.map((pItem) => pItem.name), ['Renommé', 'Autre']);
      expect(vStore.saved, hasLength(2));
      expect(vScheduler.permissionAsked, 1);
    },
  );

  test('un abonnement résilié sort des échéances et des rappels, puis y revient', () async {
    final vScheduler = FakeScheduler();
    final vItems = build(MemoryItemStore([sampleSubscription()]), pScheduler: vScheduler);
    await vItems.load();

    await vItems.setStopped(vItems.items.single, pStopped: true);
    expect(vItems.events, isEmpty);
    expect(vItems.stopped, hasLength(1));
    expect(vScheduler.calls.last, isEmpty);

    await vItems.setStopped(vItems.items.single, pStopped: false);
    expect(vItems.events, hasLength(1));
    expect(vItems.stopped, isEmpty);
  });

  test('remove retire l\'élément et byId ne le trouve plus', () async {
    final vItems = build(MemoryItemStore([sampleSubscription()]));
    await vItems.load();
    expect(vItems.byId('a'), isNotNull);

    await vItems.remove('a');

    expect(vItems.byId('a'), isNull);
    expect(vItems.items, isEmpty);
  });

  test('une sauvegarde qui échoue laisse les éléments en place et remonte l\'erreur', () async {
    final vStore = MemoryItemStore([sampleSubscription()]);
    final vItems = build(vStore);
    await vItems.load();
    vStore.failNextSave = true;

    await expectLater(vItems.save(sampleSubscription(pId: 'b')), throwsStateError);

    expect(vItems.items, hasLength(1));
  });

  test('un échec des rappels n\'empêche pas d\'enregistrer', () async {
    final vScheduler = FakeScheduler()..failNext = true;
    final vStore = MemoryItemStore();
    final vItems = build(vStore, pScheduler: vScheduler);

    await vItems.save(sampleSubscription());

    expect(vStore.saved, hasLength(1));
  });

  test('newId donne un identifiant différent à deux instants différents', () {
    var vTick = 0;
    final vItems = ItemsController(
      MemoryItemStore(),
      clock: () => fixedNow.add(Duration(microseconds: vTick++)),
    );

    expect(vItems.newId(), isNot(vItems.newId()));
  });

  test('replaceAll remplace tout, range et reprogramme les rappels', () async {
    final vStore = MemoryItemStore([sampleSubscription()]);
    final vScheduler = FakeScheduler();
    final vItems = build(vStore, pScheduler: vScheduler);
    await vItems.load();

    await vItems.replaceAll([sampleWarranty(), sampleUpkeep()]);

    expect(vItems.items.map((pItem) => pItem.id), ['w', 'u']);
    expect(vStore.saved, hasLength(2));
    expect(vScheduler.permissionAsked, 1);
    expect(vItems.byId('a'), isNull);
  });

  test('replaceAll par une liste vide vide tout sans demander l\'accord', () async {
    final vScheduler = FakeScheduler();
    final vItems = build(MemoryItemStore([sampleSubscription()]), pScheduler: vScheduler);
    await vItems.load();

    await vItems.replaceAll(const []);

    expect(vItems.items, isEmpty);
    expect(vScheduler.permissionAsked, 0);
    expect(vScheduler.calls.last, isEmpty);
  });

  test('le widget reçoit les échéances au chargement et après chaque changement', () async {
    final vWidget = MemoryWidgetStore();
    final vItems = ItemsController(
      MemoryItemStore([sampleSubscription()]),
      widget: vWidget,
      clock: () => fixedNow,
    );

    await vItems.load();
    expect(vWidget.writes, 1);
    expect(vWidget.last!['echeances'], hasLength(1));

    await vItems.save(sampleWarranty());
    expect(vWidget.writes, 2);
    expect(vWidget.last!['echeances'], hasLength(2));

    await vItems.remove('a');
    expect(vWidget.last!['echeances'], hasLength(1));
  });

  test('un widget qui échoue ne bloque ni la sauvegarde ni les rappels', () async {
    final vScheduler = FakeScheduler();
    final vStore = MemoryItemStore();
    final vItems = ItemsController(
      vStore,
      scheduler: vScheduler,
      widget: _BrokenWidgetStore(),
      clock: () => fixedNow,
    );
    await vItems.load();

    await vItems.save(sampleSubscription());

    expect(vStore.saved, hasLength(1));
    expect(vScheduler.calls, hasLength(2));
  });

  group('photos de factures', () {
    ItemsController withProofs(MemoryProofStore pProofs, [List<JalonItem>? pSeed]) =>
        ItemsController(
          MemoryItemStore(pSeed ?? [sampleSubscription()]),
          proofs: pProofs,
          clock: () => fixedNow,
        );

    test('attachProof range le nom de la photo sur l\'élément', () async {
      final vProofs = MemoryProofStore();
      final vItems = withProofs(vProofs);
      await vItems.load();

      final vDone = await vItems.attachProof(vItems.byId('a')!, ProofSource.camera);

      expect(vDone, isTrue);
      expect(vItems.byId('a')!.proof, 'photo.jpg');
      expect(vProofs.sources, [ProofSource.camera]);
    });

    test('une nouvelle photo efface l\'ancienne', () async {
      final vProofs = MemoryProofStore(next: 'neuve.jpg');
      final vItems = withProofs(vProofs, [sampleSubscription().copyWith(proof: 'vieille.jpg')]);
      await vItems.load();

      await vItems.attachProof(vItems.byId('a')!, ProofSource.gallery);

      expect(vItems.byId('a')!.proof, 'neuve.jpg');
      expect(vProofs.removed, ['vieille.jpg']);
    });

    test('renoncer à la photo garde l\'élément tel quel', () async {
      final vItems = withProofs(MemoryProofStore(next: null));
      await vItems.load();

      expect(await vItems.attachProof(vItems.byId('a')!, ProofSource.camera), isFalse);
      expect(vItems.byId('a')!.proof, isNull);
    });

    test('sans rangement de photos, rien ne se joint', () async {
      final vItems = build(MemoryItemStore([sampleSubscription()]));
      await vItems.load();

      expect(await vItems.attachProof(vItems.byId('a')!, ProofSource.camera), isFalse);
    });

    test('detachProof et remove effacent le fichier de la photo', () async {
      final vProofs = MemoryProofStore();
      final vItems = withProofs(vProofs, [
        sampleSubscription().copyWith(proof: 'a.jpg'),
        sampleWarranty().copyWith(proof: 'w.jpg'),
      ]);
      await vItems.load();

      await vItems.detachProof(vItems.byId('a')!);
      await vItems.remove('w');

      expect(vItems.byId('a')!.proof, isNull);
      expect(vProofs.removed, ['a.jpg', 'w.jpg']);
    });
  });

  test('les familles coupées n\'ont plus de rappel, les autres gardent les leurs', () async {
    final vScheduler = FakeScheduler();
    final vItems = build(
      MemoryItemStore([sampleSubscription(), sampleWarranty()]),
      pScheduler: vScheduler,
    );
    await vItems.load();
    final vBefore = vScheduler.calls.last.map((pOne) => pOne.event.item.family).toSet();
    expect(vBefore, {DueFamily.subscription, DueFamily.warranty});

    await vItems.setMutedFamilies({DueFamily.warranty});

    expect(vItems.mutedFamilies, {DueFamily.warranty});
    expect(vScheduler.calls.last.map((pOne) => pOne.event.item.family).toSet(), {
      DueFamily.subscription,
    });
    final vCalls = vScheduler.calls.length;
    await vItems.setMutedFamilies({DueFamily.warranty});
    expect(vScheduler.calls, hasLength(vCalls));
  });

  test('une pause coupe tous les rappels jusqu\'au jour choisi, puis ils reviennent', () async {
    final vScheduler = FakeScheduler();
    final vItems = build(MemoryItemStore([sampleSubscription()]), pScheduler: vScheduler);
    await vItems.load();
    expect(vScheduler.calls.last, isNotEmpty);

    await vItems.setPausedUntil(DateTime(2026, 12, 31));

    expect(vScheduler.calls.last, isEmpty);

    final vCalls = vScheduler.calls.length;
    await vItems.setPausedUntil(DateTime(2026, 12, 31));
    expect(vScheduler.calls, hasLength(vCalls));

    await vItems.setPausedUntil(null);

    expect(vScheduler.calls.last, isNotEmpty);
  });

  test(
    'l\'heure des rappels déplace tous les rappels, sans reprogrammer si elle ne change pas',
    () async {
      final vScheduler = FakeScheduler();
      final vItems = build(MemoryItemStore([sampleSubscription()]), pScheduler: vScheduler);
      await vItems.load();
      expect(vScheduler.calls.last.every((pOne) => pOne.at.hour == 9), isTrue);

      await vItems.setReminderHour(18);

      expect(vScheduler.calls.last, isNotEmpty);
      expect(vScheduler.calls.last.every((pOne) => pOne.at.hour == 18), isTrue);
      final vCalls = vScheduler.calls.length;
      await vItems.setReminderHour(18);
      expect(vScheduler.calls, hasLength(vCalls));
    },
  );

  test('les relances de démarches sont programmées avec les rappels, une fois chacune', () async {
    final vScheduler = FakeScheduler();
    final vItems = build(MemoryItemStore([sampleSubscription()]), pScheduler: vScheduler);
    await vItems.load();
    final vFollow = FollowUpReminder(
      at: DateTime(2026, 12, 16, 9),
      title: 'Demande test',
      days: 15,
    );

    await vItems.setFollowUps([vFollow]);

    expect(vScheduler.followUpCalls.last, [vFollow]);
    expect(vScheduler.calls.last, isNotEmpty);
    final vCalls = vScheduler.calls.length;
    await vItems.setFollowUps([vFollow]);
    expect(vScheduler.calls, hasLength(vCalls));

    await vItems.setFollowUps(const []);
    expect(vScheduler.followUpCalls.last, isEmpty);
  });

  test('save note ce qui change dans le journal de l\'élément', () async {
    final vItems = build(MemoryItemStore([sampleSubscription()]));
    await vItems.load();
    final vOld = vItems.byId('a')!;

    // Un élément reconstruit sans journal, comme le fait le formulaire
    await vItems.save(
      JalonItem(
        id: 'a',
        family: DueFamily.subscription,
        name: 'Streaming plus',
        amountCents: vOld.amountCents,
        period: vOld.period,
        renewal: vOld.renewal,
      ),
    );
    await vItems.setStopped(vItems.byId('a')!, pStopped: true);

    final vChanges = vItems.byId('a')!.changes;
    expect(vChanges.map((pChange) => pChange.kind), [ItemChangeKind.name, ItemChangeKind.stopped]);
    expect(vChanges.first.from, 'Streaming test');
    expect(vChanges.first.to, 'Streaming plus');
    expect(vChanges.first.date, fixedNow);
  });

  test('un nouvel élément commence sans journal', () async {
    final vItems = build(MemoryItemStore([]));
    await vItems.save(sampleSubscription());

    expect(vItems.byId('a')!.changes, isEmpty);
  });
}

class _BrokenWidgetStore implements WidgetStore {
  @override
  Future<void> write(Map<String, Object?> pPayload) async =>
      throw const FileSystemException('plein');
}
