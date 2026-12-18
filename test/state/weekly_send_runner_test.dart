import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/pc_bridge.dart';
import 'package:jalon/logic/recovery_crypto.dart';
import 'package:jalon/logic/weekly_send.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/state/weekly_send_runner.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/pc_bridge_store.dart';
import 'package:jalon/storage/weekly_send_store.dart';

import '../support/fakes.dart';
import '../ui/backup_pc_test.dart' show MemoryPcLink;

const _ready = PcBridge(host: '192.168.1.20', token: 'jeton-fictif');

void main() {
  late ItemsController vItems;
  late RecoveryKeys vKeys;

  setUp(() async {
    vItems = ItemsController(MemoryItemStore([sampleSubscription()]), clock: () => fixedNow);
    await vItems.load();
    vKeys = await newRecoveryKeys();
  });

  Future<WeeklySendResult> run(
    MemoryWeeklySendStore pStore,
    MemoryPcLink pLink,
    PcBridge pBridge,
  ) => runWeeklySend(
    pStore: pStore,
    pBridgeStore: MemoryPcBridgeStore(pBridge),
    pLink: pLink,
    pItems: vItems,
    pNow: fixedNow,
  );

  test(
    'l\'envoi dépose la sauvegarde chiffrée pour la clé et les échéances, puis date l\'envoi',
    () async {
      final vStore = MemoryWeeklySendStore(WeeklySend(enabled: true, publicKey: vKeys.publicKey));
      final vLink = MemoryPcLink();

      expect(await run(vStore, vLink, _ready), WeeklySendResult.sent);

      final vNames = vLink.sent.keys.toList();
      expect(vNames, hasLength(2));
      expect(vNames.first, startsWith('jalon-sauvegarde-hebdo-'));
      expect(vNames.last, startsWith('jalon-echeances-'));
      final vClear = await decryptWithRecovery(vLink.sent[vNames.first]!, vKeys.recovery);
      expect(jsonDecode(vClear!) as Map, contains('items'));
      expect(vStore.saved.lastSent, fixedNow);
    },
  );

  test('rien ne part quand l\'envoi est éteint ou qu\'il date de moins d\'une semaine', () async {
    final vLink = MemoryPcLink();

    expect(await run(MemoryWeeklySendStore(), vLink, _ready), WeeklySendResult.notDue);
    final vRecent = MemoryWeeklySendStore(
      WeeklySend(
        enabled: true,
        publicKey: vKeys.publicKey,
        lastSent: fixedNow.subtract(const Duration(days: 2)),
      ),
    );
    expect(await run(vRecent, vLink, _ready), WeeklySendResult.notDue);
    expect(vLink.sent, isEmpty);
  });

  test('sans PC réglé, rien ne part', () async {
    final vStore = MemoryWeeklySendStore(WeeklySend(enabled: true, publicKey: vKeys.publicKey));

    expect(await run(vStore, MemoryPcLink(), const PcBridge()), WeeklySendResult.noBridge);
    expect(vStore.saved.lastSent, isNull);
  });

  test('un PC qui refuse ou une clé illisible laissent la date, pour réessayer', () async {
    final vStore = MemoryWeeklySendStore(WeeklySend(enabled: true, publicKey: vKeys.publicKey));

    expect(await run(vStore, MemoryPcLink(refuseFrom: 1), _ready), WeeklySendResult.failed);
    final vBad = MemoryWeeklySendStore(const WeeklySend(enabled: true, publicKey: 'illisible'));

    expect(await run(vBad, MemoryPcLink(), _ready), WeeklySendResult.failed);
    expect(vStore.saved.lastSent, isNull);
    expect(vBad.saved.lastSent, isNull);
  });
}
