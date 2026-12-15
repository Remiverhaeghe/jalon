import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/pc_bridge.dart';
import 'package:jalon/storage/pc_bridge_store.dart';

void main() {
  late Directory vRoot;

  setUp(() async => vRoot = await Directory.systemTemp.createTemp('jalon_pont'));
  tearDown(() => vRoot.delete(recursive: true));

  test('sans fichier, le pont est vide ; enregistré, il se relit', () async {
    final vStore = FilePcBridgeStore(File('${vRoot.path}/sous/pont-pc.json'));

    expect((await vStore.load()).isValid, isFalse);

    await vStore.save(const PcBridge(host: '192.168.1.20', token: 'jeton-fictif'));

    final vRead = await vStore.load();
    expect(vRead.host, '192.168.1.20');
    expect(vRead.token, 'jeton-fictif');
    expect(File('${vRoot.path}/sous/pont-pc.json.tmp').existsSync(), isFalse);
  });

  test('la version en mémoire garde le dernier réglage', () async {
    final vStore = MemoryPcBridgeStore();

    await vStore.save(const PcBridge(host: '10.0.0.2', token: 'abcdefgh'));

    expect((await vStore.load()).host, '10.0.0.2');
  });
}
