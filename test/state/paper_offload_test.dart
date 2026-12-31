import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/activity_log.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/pc_bridge.dart';
import 'package:jalon/logic/recovery_crypto.dart';
import 'package:jalon/logic/weekly_send.dart';
import 'package:jalon/state/paper_offload.dart';
import 'package:jalon/state/paper_send.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/storage/pc_bridge_store.dart';
import 'package:jalon/storage/weekly_send_store.dart';

import '../support/fakes.dart';
import '../ui/backup_pc_test.dart' show MemoryPcLink;

const _ready = PcBridge(host: '192.168.1.20', token: 'jeton-fictif');

void main() {
  late RecoveryKeys vKeys;
  late MemoryProofStore vProofs;
  late PapersController vPapers;

  Paper old() => vPapers.data.papers.first;

  setUp(() async {
    ActivityLog.current = ActivityLog();
    vKeys = await newRecoveryKeys();
    vProofs = MemoryProofStore()..names.add('p-1.pdf');
    vPapers = PapersController(
      MemoryPaperStore(
        PaperData(
          papers: [
            Paper(
              id: 'p',
              folderId: 'f',
              kind: PaperKind.phoneBill,
              period: DateTime(2020, 1),
              proof: 'p-1.pdf',
            ),
          ],
        ),
      ),
      proofs: vProofs,
      clock: () => fixedNow,
    );
    await vPapers.load();
  });

  Future<PaperSendResult> offload(MemoryWeeklySendStore pWeekly, MemoryPcLink pLink) =>
      offloadPaper(
        pPapers: vPapers,
        pPaper: old(),
        pFileName: 'Facture.pdf',
        pFolders: const ['Téléphone'],
        pWeekly: pWeekly,
        pBridge: MemoryPcBridgeStore(_ready),
        pLink: pLink,
      );

  test('le papier part chiffré au PC puis son fichier quitte le téléphone', () async {
    final vLink = MemoryPcLink();
    final vWeekly = MemoryWeeklySendStore(WeeklySend(enabled: true, publicKey: vKeys.publicKey));

    expect(await offload(vWeekly, vLink), PaperSendResult.sent);

    expect(vLink.sent, hasLength(1));
    expect(old().offloaded, isTrue);
    expect(old().proof, isNull);
    expect(vProofs.removed, ['p-1.pdf']);
  });

  test('sans accord du PC, rien n\'est effacé', () async {
    final vWeekly = MemoryWeeklySendStore(WeeklySend(enabled: true, publicKey: vKeys.publicKey));

    expect(await offload(vWeekly, MemoryPcLink(refuseFrom: 0)), PaperSendResult.failed);
    expect(await offload(MemoryWeeklySendStore(), MemoryPcLink()), PaperSendResult.noKey);

    expect(old().offloaded, isFalse);
    expect(old().proof, 'p-1.pdf');
    expect(vProofs.removed, isEmpty);
  });

  test('un fichier encore gardé par un autre papier n\'est pas effacé', () async {
    await vPapers.replaceAll(
      PaperData(
        papers: [
          ...vPapers.data.papers,
          Paper(
            id: 'q',
            folderId: 'g',
            kind: PaperKind.phoneBill,
            period: DateTime(2020, 1),
            proof: 'p-1.pdf',
          ),
        ],
      ),
    );
    final vWeekly = MemoryWeeklySendStore(WeeklySend(enabled: true, publicKey: vKeys.publicKey));

    await offload(vWeekly, MemoryPcLink());

    expect(vProofs.removed, isEmpty);
  });

  test('remettre le fichier redonne un papier complet', () async {
    final vWeekly = MemoryWeeklySendStore(WeeklySend(enabled: true, publicKey: vKeys.publicKey));
    await offload(vWeekly, MemoryPcLink());
    vProofs.next = 'retour.pdf';

    expect(await restorePaper(vPapers, old()), isTrue);

    expect(old().offloaded, isFalse);
    expect(old().proof, 'retour.pdf');
    expect(await restorePaper(vPapers, old()), isFalse);
  });

  test('renoncer au choix du fichier ne change rien', () async {
    final vWeekly = MemoryWeeklySendStore(WeeklySend(enabled: true, publicKey: vKeys.publicKey));
    await offload(vWeekly, MemoryPcLink());
    vProofs.next = null;

    expect(await restorePaper(vPapers, old()), isFalse);
    expect(old().offloaded, isTrue);
  });

  test('l\'état archivé survit à l\'enregistrement', () {
    final vBack = Paper.fromJson(old().withOffloaded(pOffloaded: true).toJson());

    expect(vBack?.offloaded, isTrue);
    expect(vBack?.proof, isNull);
  });
}
