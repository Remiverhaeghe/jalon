import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/storage/file_item_store.dart';
import 'package:jalon/storage/item_store.dart';

void main() {
  late Directory vDir;
  late File vFile;
  late FileItemStore vStore;

  setUp(() async {
    vDir = await Directory.systemTemp.createTemp('jalon_test');
    vFile = File('${vDir.path}/jalon.json');
    vStore = FileItemStore(vFile);
  });

  tearDown(() async {
    await vDir.delete(recursive: true);
  });

  const vFibre = JalonItem(
    id: 'f',
    family: DueFamily.subscription,
    name: 'Fibre',
    amountCents: 2999,
    period: BillingPeriod.monthly,
  );

  test('sans fichier, la liste est vide', () async {
    expect(await vStore.load(), isEmpty);
  });

  test('ce qui est rangé revient à la lecture', () async {
    await vStore.save([vFibre]);
    final vBack = await vStore.load();

    expect(vBack.single.name, 'Fibre');
    expect(vBack.single.amountCents, 2999);
    expect(File('${vFile.path}.tmp').existsSync(), isFalse);
  });

  test('un fichier abîmé est mis de côté et la liste repart vide', () async {
    await vFile.writeAsString('{pas du json');

    expect(await vStore.load(), isEmpty);
    expect(File('${vFile.path}.abime').readAsStringSync(), '{pas du json');
  });

  test('un fichier sans liste d\'éléments donne une liste vide', () async {
    await vFile.writeAsString('{"v":1}');

    expect(await vStore.load(), isEmpty);
  });

  test('les entrées inutilisables sont écartées, les autres gardées', () async {
    await vFile.writeAsString(
      '{"v":1,"items":[42,{"id":"a","family":"upkeep","name":"Chaudière"}]}',
    );

    expect((await vStore.load()).map((pItem) => pItem.name), ['Chaudière']);
  });

  test('le rangement en mémoire garde la dernière liste et peut échouer une fois', () async {
    final vMemory = MemoryItemStore();
    await vMemory.save([vFibre]);

    expect((await vMemory.load()).single.id, 'f');

    vMemory.failNextSave = true;
    await expectLater(vMemory.save(const []), throwsStateError);
    await vMemory.save(const []);

    expect(await vMemory.load(), isEmpty);
  });
}
