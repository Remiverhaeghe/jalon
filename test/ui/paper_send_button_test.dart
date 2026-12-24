import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/pc_bridge.dart';
import 'package:jalon/logic/recovery_crypto.dart';
import 'package:jalon/logic/weekly_send.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/storage/pc_bridge_store.dart';
import 'package:jalon/storage/weekly_send_store.dart';
import 'package:jalon/ui/folder_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';
import 'backup_pc_test.dart' show MemoryPcLink;

Future<void> _open(
  WidgetTester pTester, {
  required MemoryWeeklySendStore? pWeekly,
  required MemoryPcLink pLink,
}) async {
  final vPapers = PapersController(
    MemoryPaperStore(
      PaperData(
        folders: const [PaperFolder(id: 'f', name: 'Dossier test')],
        papers: [
          Paper(
            id: 'p',
            folderId: 'f',
            kind: PaperKind.payslip,
            period: DateTime(2026, 9),
            proof: 'p-1.pdf',
          ),
        ],
      ),
    ),
    proofs: MemoryProofStore()..names.add('p-1.pdf'),
    clock: () => fixedNow,
  );
  await vPapers.load();
  pTester.view.physicalSize = const Size(800, 3200);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await pTester.pumpWidget(
    localized(
      FolderScreen(
        papers: vPapers,
        folderId: 'f',
        pcBridge: MemoryPcBridgeStore(const PcBridge(host: '192.168.1.20', token: 'jeton-fictif')),
        weeklySend: pWeekly,
        pcLink: pLink,
      ),
    ),
  );
}

void main() {
  testWidgets('un papier part au PC, chiffré, et le dit', (pTester) async {
    final vKeys = await newRecoveryKeys();
    final vLink = MemoryPcLink();
    await _open(
      pTester,
      pWeekly: MemoryWeeklySendStore(WeeklySend(enabled: true, publicKey: vKeys.publicKey)),
      pLink: vLink,
    );
    await pTester.tap(find.byKey(const Key('paper-send-p')));
    await pTester.pumpAndSettle();

    expect(vLink.sent.keys.single, startsWith('jalon-papier-'));
    expect(find.text('Envoyé au PC, chiffré.'), findsOneWidget);
  });

  testWidgets('sans clé de l\'envoi hebdomadaire, rien ne part et l\'appli dit pourquoi', (
    pTester,
  ) async {
    final vLink = MemoryPcLink();
    await _open(pTester, pWeekly: MemoryWeeklySendStore(), pLink: vLink);
    await pTester.tap(find.byKey(const Key('paper-send-p')));
    await pTester.pumpAndSettle();

    expect(vLink.sent, isEmpty);
    expect(find.textContaining('envoi chaque semaine'), findsOneWidget);
  });

  testWidgets('un refus du PC le dit', (pTester) async {
    final vKeys = await newRecoveryKeys();
    await _open(
      pTester,
      pWeekly: MemoryWeeklySendStore(WeeklySend(enabled: true, publicKey: vKeys.publicKey)),
      pLink: MemoryPcLink(refuseFrom: 0),
    );
    await pTester.tap(find.byKey(const Key('paper-send-p')));
    await pTester.pumpAndSettle();

    expect(find.textContaining('Envoi impossible'), findsOneWidget);
  });

  testWidgets('sans envoi hebdomadaire réglé, pas de bouton', (pTester) async {
    await _open(pTester, pWeekly: null, pLink: MemoryPcLink());

    expect(find.byKey(const Key('paper-send-p')), findsNothing);
  });

  testWidgets('tout le dossier part au PC, un fichier par papier', (pTester) async {
    final vKeys = await newRecoveryKeys();
    final vLink = MemoryPcLink();
    await _open(
      pTester,
      pWeekly: MemoryWeeklySendStore(WeeklySend(enabled: true, publicKey: vKeys.publicKey)),
      pLink: vLink,
    );
    await pTester.tap(find.byKey(const Key('folder-send-pc')));
    await pTester.pumpAndSettle();

    expect(vLink.sent.keys.single, startsWith('jalon-papier-1-'));
    expect(find.text('1 papier envoyé au PC, chiffré.'), findsOneWidget);
  });

  testWidgets('envoyer le dossier sans clé le dit et ne part rien', (pTester) async {
    final vLink = MemoryPcLink();
    await _open(pTester, pWeekly: MemoryWeeklySendStore(), pLink: vLink);
    await pTester.tap(find.byKey(const Key('folder-send-pc')));
    await pTester.pumpAndSettle();

    expect(vLink.sent, isEmpty);
    expect(find.textContaining('envoi chaque semaine'), findsOneWidget);
  });
}
