import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/state/consultation_mode.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/paper_store.dart';

import '../support/fakes.dart';

void main() {
  tearDown(() => ConsultationMode.active = false);

  test('en mode consultation, ajouter, modifier ou supprimer un élément ne change rien', () async {
    final vItems = ItemsController(MemoryItemStore([sampleSubscription()]), clock: () => fixedNow);
    await vItems.load();

    ConsultationMode.active = true;
    await vItems.save(sampleSubscription(pId: 'b'));
    await vItems.remove('a');
    await vItems.replaceAll(const []);

    expect(vItems.allItems.map((pItem) => pItem.id), ['a']);

    ConsultationMode.active = false;
    await vItems.save(sampleSubscription(pId: 'b'));

    expect(vItems.allItems.map((pItem) => pItem.id), ['a', 'b']);
  });

  test('en mode consultation, aucun dossier de papiers ne se crée', () async {
    final vPapers = PapersController(MemoryPaperStore(), clock: () => fixedNow);
    await vPapers.load();

    ConsultationMode.active = true;
    await vPapers.addFolder('Dossier test');

    expect(vPapers.folders, isEmpty);

    ConsultationMode.active = false;
    await vPapers.addFolder('Dossier test');

    expect(vPapers.folders, hasLength(1));
  });
}
