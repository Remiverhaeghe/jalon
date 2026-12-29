import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/pc_bridge.dart';
import 'package:jalon/storage/pc_bridge_store.dart';
import 'package:jalon/ui/pc_box_picker.dart';

import 'backup_pc_test.dart' show MemoryPcLink;

void main() {
  PcBoxResult result() => PcBoxResult(
    files: [Uint8List(1), Uint8List(1), Uint8List(1)],
    names: const ['a.pdf', 'b.pdf', 'c.pdf'],
  );

  test('seuls les fichiers rangés passent dans l\'historique, les autres restent', () async {
    final vLink = MemoryPcLink()
      ..box.addAll({'a.pdf': 'x', 'b.pdf': 'y', 'c.pdf': 'z'});
    final vStore = MemoryPcBridgeStore(
      const PcBridge(host: '192.168.1.20', token: 'jeton-fictif'),
    );

    final vMoved = await archiveOnPc(vStore, vLink, result(), {0, 2, 7, -1});

    expect(vMoved, 2);
    expect(vLink.history.keys, unorderedEquals(['a.pdf', 'c.pdf']));
    expect(vLink.box.keys, ['b.pdf']);
  });

  test('un refus du PC n\'arrête pas les suivants et ne compte pas', () async {
    final vLink = MemoryPcLink()
      ..box['a.pdf'] = 'x'
      ..historyError = 'le récepteur a répondu 404';
    final vStore = MemoryPcBridgeStore(
      const PcBridge(host: '192.168.1.20', token: 'jeton-fictif'),
    );

    expect(await archiveOnPc(vStore, vLink, result(), {0, 1}), 0);
    expect(vLink.box.keys, ['a.pdf']);
  });
}
