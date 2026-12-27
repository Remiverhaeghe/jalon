import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/self_test.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/ui/diagnostics.dart';

import '../support/fakes.dart';

void main() {
  test('la vérification de relecture relit la sauvegarde et retrouve les éléments', () async {
    final vItems = ItemsController(MemoryItemStore(), clock: () => fixedNow);
    await vItems.load();
    await vItems.save(
      const JalonItem(id: 'a', family: DueFamily.subscription, name: 'Contrat test'),
    );

    final vResults = await runSelfTest(selfChecks(vItems, null));
    final vRestore = vResults.firstWhere((pOne) => pOne.id == 'restore');

    expect(vRestore.ok, isTrue);
    expect(vRestore.detail, '1');
  });
}
