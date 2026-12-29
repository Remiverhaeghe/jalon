import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/activity_log.dart';
import 'package:jalon/logic/backup.dart';
import 'package:jalon/logic/crash_log.dart';
import 'package:jalon/logic/pc_bridge.dart';
import 'package:jalon/logic/secret_box.dart';
import 'package:jalon/net/pc_link.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/pc_bridge_store.dart';
import 'package:jalon/ui/backup_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

/// Récepteur en mémoire : garde ce qui est déposé, ou refuse à partir du dépôt [refuseFrom].
class MemoryPcLink implements PcLink {
  MemoryPcLink({this.refuseFrom});

  final int? refuseFrom;
  final sent = <String, String>{};

  /// Ce que le PC garde pour le téléphone ; [boxError] fait refuser la lecture.
  final box = <String, String>{};
  String? boxError;

  @override
  Future<void> send(PcBridge pBridge, String pFileName, List<int> pBytes) async {
    if (refuseFrom != null && sent.length >= refuseFrom!) {
      throw const PcLinkException('jeton refusé par le récepteur');
    }
    sent[pFileName] = utf8.decode(pBytes);
  }

  @override
  Future<List<PcBoxFile>> listBox(PcBridge pBridge) async {
    if (boxError != null) {
      throw PcLinkException(boxError!);
    }

    return [for (final vEntry in box.entries) PcBoxFile(vEntry.key, vEntry.value.length)];
  }

  @override
  Future<Uint8List> fetch(PcBridge pBridge, String pFileName) async =>
      Uint8List.fromList(utf8.encode(box[pFileName]!));

  /// Ce qui est passé dans l'historique du PC ; [historyError] fait refuser le rangement.
  final history = <String, String>{};
  String? historyError;

  @override
  Future<void> markDone(PcBridge pBridge, String pFileName) async {
    if (historyError != null) {
      throw PcLinkException(historyError!);
    }
    history[pFileName] = box.remove(pFileName) ?? '';
  }
}

const _ready = PcBridge(host: '192.168.1.20', token: 'jeton-fictif');

Future<void> open(
  WidgetTester pTester, {
  required PcBridgeStore? pStore,
  required MemoryPcLink pLink,
  CrashLog? pCrashLog,
}) async {
  final vItems = ItemsController(MemoryItemStore([sampleSubscription()]), clock: () => fixedNow);
  await vItems.load();
  pTester.view.physicalSize = const Size(800, 3200);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await pTester.pumpWidget(
    localized(
      BackupScreen(
        items: vItems,
        sealIterations: 1000,
        crashLog: pCrashLog,
        pcBridge: pStore,
        pcLink: pLink,
      ),
    ),
  );
}

Future<void> passphrase(WidgetTester pTester) async {
  await pTester.enterText(find.byKey(const Key('passphrase')), 'mot de passe fictif');
  await pTester.tap(find.byKey(const Key('passphrase-ok')));
  await pTester.pumpAndSettle();
}

void main() {
  // Le journal de l'appli est commun : chaque test part d'un journal vide
  setUp(() => ActivityLog.current = ActivityLog());

  testWidgets('tout envoyer dépose la sauvegarde chiffrée, les échéances et les plantages', (
    pTester,
  ) async {
    final vLink = MemoryPcLink();
    final vCrash = CrashLog()..record(StateError('x'), StackTrace.current, fixedNow);
    await open(pTester, pStore: MemoryPcBridgeStore(_ready), pLink: vLink, pCrashLog: vCrash);

    await pTester.tap(find.byKey(const Key('backup-pc')));
    await pTester.pumpAndSettle();
    await passphrase(pTester);

    expect(vLink.sent.keys, [
      'jalon-sauvegarde-chiffree-20261206-100000.json',
      'jalon-echeances-20261206-100000.json',
      'jalon-etat-20261206-100000.txt',
      'jalon-plantages-20261206-100000.txt',
    ]);
    final vBackup = vLink.sent.values.first;
    expect(isSealed(vBackup), isTrue);
    expect(vBackup, isNot(contains('Streaming test')));
    expect(find.text('4 fichiers déposés sur le PC.'), findsOneWidget);
  });

  testWidgets('sans plantage noté, le journal ne part pas', (pTester) async {
    final vLink = MemoryPcLink();
    await open(pTester, pStore: MemoryPcBridgeStore(_ready), pLink: vLink, pCrashLog: CrashLog());

    await pTester.tap(find.byKey(const Key('backup-pc')));
    await pTester.pumpAndSettle();
    await passphrase(pTester);

    expect(vLink.sent, hasLength(2));
  });

  testWidgets('le journal de l\'appli part quand il a des lignes', (pTester) async {
    final vLink = MemoryPcLink();
    noteActivity('rappels', '3 rappel(s) programmés');
    await open(pTester, pStore: MemoryPcBridgeStore(_ready), pLink: vLink, pCrashLog: CrashLog());

    await pTester.tap(find.byKey(const Key('backup-pc')));
    await pTester.pumpAndSettle();
    await passphrase(pTester);

    final vNames = vLink.sent.keys.toList();
    final vJournal = vNames.firstWhere((pName) => pName.startsWith('jalon-journal-2026'));
    expect(vJournal, endsWith('.txt'));
    expect(vLink.sent[vJournal], contains('3 rappel(s) programmés'));
    final vReport = vNames.firstWhere((pName) => pName.startsWith('jalon-rapport-2026'));
    expect(vLink.sent[vReport], contains('3 rappel(s) programmés'));
    expect(vNames.any((pName) => pName.startsWith('jalon-journal-erreurs-2026')), isTrue);
  });

  testWidgets('au premier envoi, le réglage est demandé puis gardé', (pTester) async {
    final vStore = MemoryPcBridgeStore();
    final vLink = MemoryPcLink();
    await open(pTester, pStore: vStore, pLink: vLink);

    await pTester.tap(find.byKey(const Key('backup-pc')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('pc-host')), '8.8.8.8');
    await pTester.enterText(find.byKey(const Key('pc-token')), 'jeton-fictif');
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('pc-invalid')), findsOneWidget);

    await pTester.enterText(find.byKey(const Key('pc-host')), '192.168.1.20');
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('pc-save')));
    await pTester.pumpAndSettle();
    await passphrase(pTester);

    expect(vStore.saved.host, '192.168.1.20');
    expect(vLink.sent, hasLength(2));
  });

  testWidgets('un refus arrête le dépôt et dit pourquoi', (pTester) async {
    final vLink = MemoryPcLink(refuseFrom: 1);
    await open(pTester, pStore: MemoryPcBridgeStore(_ready), pLink: vLink);

    await pTester.tap(find.byKey(const Key('backup-pc')));
    await pTester.pumpAndSettle();
    await passphrase(pTester);

    expect(vLink.sent, hasLength(1));
    expect(find.text('Dépôt arrêté : jeton refusé par le récepteur'), findsOneWidget);
  });

  testWidgets('régler le PC change le réglage gardé, annuler ne change rien', (pTester) async {
    final vStore = MemoryPcBridgeStore(_ready);
    await open(pTester, pStore: vStore, pLink: MemoryPcLink());

    await pTester.tap(find.byKey(const Key('backup-pc-settings')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('pc-port')), '9000');
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('pc-save')));
    await pTester.pumpAndSettle();
    expect(vStore.saved.port, 9000);

    await pTester.tap(find.byKey(const Key('backup-pc-settings')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.text('Annuler'));
    await pTester.pumpAndSettle();
    expect(vStore.saved.port, 9000);
  });

  testWidgets('sans réglage possible (web), les boutons du PC n\'apparaissent pas', (
    pTester,
  ) async {
    await open(pTester, pStore: null, pLink: MemoryPcLink());

    expect(find.byKey(const Key('backup-pc')), findsNothing);
    expect(find.byKey(const Key('backup-pc-settings')), findsNothing);
  });

  testWidgets('renoncer au mot de passe n\'envoie rien', (pTester) async {
    final vLink = MemoryPcLink();
    await open(pTester, pStore: MemoryPcBridgeStore(_ready), pLink: vLink);

    await pTester.tap(find.byKey(const Key('backup-pc')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.text('Annuler'));
    await pTester.pumpAndSettle();

    expect(vLink.sent, isEmpty);
  });

  testWidgets('une sauvegarde posée sur le PC se récupère et se restaure', (pTester) async {
    final vLink = MemoryPcLink();
    await open(pTester, pStore: MemoryPcBridgeStore(_ready), pLink: vLink);
    vLink.box['sauvegarde.json'] = exportBackup([sampleSubscription()], fixedNow);
    await pTester.tap(find.byKey(const Key('backup-restore-pc')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('pcbox-get')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('restore-preview')), findsOneWidget);

    // Annulée : la sauvegarde reste dans la boîte du PC, rien ne passe dans l'historique
    await pTester.tap(find.text('Annuler'));
    await pTester.pumpAndSettle();
    expect(vLink.box.keys, ['sauvegarde.json']);
    expect(vLink.history, isEmpty);
  });

  testWidgets('sans pont PC, pas de restauration depuis le PC', (pTester) async {
    await open(pTester, pStore: null, pLink: MemoryPcLink());

    expect(find.byKey(const Key('backup-restore-pc')), findsNothing);
  });
}
