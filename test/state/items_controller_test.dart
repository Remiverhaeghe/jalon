import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/storage/item_store.dart';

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
}
