import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/demo_data.dart';
import 'package:jalon/state/consultation_mode.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/storage/item_store.dart';

import '../support/fakes.dart';

void main() {
  tearDown(() => ConsultationMode.active = false);

  test('le jeu d\'exemples a un élément par famille et des identifiants distincts', () {
    final vItems = demoItems(fixedNow);

    expect(vItems.map((pItem) => pItem.family).toSet(), hasLength(3));
    expect(vItems.map((pItem) => pItem.id).toSet(), hasLength(vItems.length));
    expect(vItems.every((pItem) => pItem.id.startsWith(demoIdPrefix)), isTrue);
  });

  test('il s\'ajoute sur une appli vide, jamais sur de vraies données', () async {
    final vEmpty = ItemsController(MemoryItemStore(), clock: () => fixedNow);
    await vEmpty.load();

    expect(await vEmpty.loadDemo(), isTrue);
    expect(vEmpty.allItems, hasLength(demoItems(fixedNow).length));
    expect(await vEmpty.loadDemo(), isFalse);

    final vFilled = ItemsController(MemoryItemStore([sampleSubscription()]), clock: () => fixedNow);
    await vFilled.load();

    expect(await vFilled.loadDemo(), isFalse);
    expect(vFilled.allItems, hasLength(1));
  });

  test('en mode consultation, rien n\'est ajouté', () async {
    final vItems = ItemsController(MemoryItemStore(), clock: () => fixedNow);
    await vItems.load();
    ConsultationMode.active = true;

    expect(await vItems.loadDemo(), isFalse);
    expect(vItems.allItems, isEmpty);
  });
}
