import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/activity_log.dart';
import 'package:jalon/logic/pc_bridge.dart';
import 'package:jalon/logic/recovery_crypto.dart';
import 'package:jalon/logic/weekly_send.dart';
import 'package:jalon/state/paper_send.dart';
import 'package:jalon/storage/pc_bridge_store.dart';
import 'package:jalon/storage/weekly_send_store.dart';

import '../support/fakes.dart';
import '../ui/backup_pc_test.dart' show MemoryPcLink;

const _ready = PcBridge(host: '192.168.1.20', token: 'jeton-fictif');

void main() {
  late RecoveryKeys vKeys;
  late MemoryProofStore vProofs;

  setUp(() async {
    ActivityLog.current = ActivityLog();
    vKeys = await newRecoveryKeys();
    vProofs = MemoryProofStore()..names.add('p-1.pdf');
  });

  Future<PaperSendResult> send(
    MemoryWeeklySendStore pWeekly,
    MemoryPcLink pLink, {
    PcBridge pBridge = _ready,
    String pName = 'p-1.pdf',
  }) => sendPaperToPc(
    pProofName: pName,
    pProofs: vProofs,
    pWeekly: pWeekly,
    pBridgeStore: MemoryPcBridgeStore(pBridge),
    pLink: pLink,
    pNow: fixedNow,
  );

  test('le papier part chiffré pour la clé, sous un nom qui ne dit rien de lui', () async {
    final vLink = MemoryPcLink();
    final vWeekly = MemoryWeeklySendStore(WeeklySend(enabled: true, publicKey: vKeys.publicKey));

    expect(await send(vWeekly, vLink), PaperSendResult.sent);

    expect(vLink.sent.keys.single, startsWith('jalon-papier-'));
    final vClear = await decryptWithRecovery(vLink.sent.values.single, vKeys.recovery);
    final vPaper = (jsonDecode(vClear!) as Map)['papier'] as Map;
    expect(vPaper['nom'], 'p-1.pdf');
    expect(base64Decode(vPaper['donnees'] as String), isA<Uint8List>());
    expect(vLink.sent.values.single, isNot(contains('p-1.pdf')));
  });

  test('rien ne part sans clé, sans PC réglé ou sans fichier', () async {
    final vLink = MemoryPcLink();
    final vReady = MemoryWeeklySendStore(WeeklySend(enabled: true, publicKey: vKeys.publicKey));

    expect(await send(MemoryWeeklySendStore(), vLink), PaperSendResult.noKey);
    expect(await send(vReady, vLink, pBridge: const PcBridge()), PaperSendResult.noBridge);
    expect(await send(vReady, vLink, pName: 'absent.pdf'), PaperSendResult.missing);
    expect(vLink.sent, isEmpty);
  });

  test('un refus du PC se rapporte sans rien perdre', () async {
    final vWeekly = MemoryWeeklySendStore(WeeklySend(enabled: true, publicKey: vKeys.publicKey));

    expect(await send(vWeekly, MemoryPcLink(refuseFrom: 0)), PaperSendResult.failed);
  });
}
