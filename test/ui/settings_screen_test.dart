import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/activity_log.dart';
import 'package:jalon/logic/crash_log.dart';
import 'package:jalon/logic/pc_bridge.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/pc_bridge_store.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/settings_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';
import 'backup_pc_test.dart' show MemoryPcLink;

const _ready = PcBridge(host: '192.168.1.20', token: 'jeton-fictif');

Future<void> open(
  WidgetTester pTester, {
  required MemoryPcLink pLink,
  CrashLog? pCrash,
  PcBridgeStore? pStore,
}) async {
  final vItems = ItemsController(MemoryItemStore(), clock: () => fixedNow);
  await vItems.load();
  final vSettings = SettingsController(MemorySettingsStore());
  await vSettings.load();
  pTester.view.physicalSize = const Size(800, 3200);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await pTester.pumpWidget(
    localized(
      SettingsScreen(
        items: vItems,
        settings: vSettings,
        crashLog: pCrash,
        pcBridge: pStore,
        pcLink: pLink,
      ),
    ),
  );
}

void main() {
  setUp(() => ActivityLog.current = ActivityLog());

  testWidgets('sans réglage du PC, le bouton d\'envoi du journal n\'apparaît pas', (pTester) async {
    await open(pTester, pLink: MemoryPcLink());

    expect(find.byKey(const Key('settings-send-log')), findsNothing);
  });

  testWidgets('journal vide : rien n\'est envoyé et on le dit', (pTester) async {
    final vLink = MemoryPcLink();
    await open(pTester, pLink: vLink, pStore: MemoryPcBridgeStore(_ready));

    await pTester.tap(find.byKey(const Key('settings-send-log')));
    await pTester.pumpAndSettle();

    expect(vLink.sent, isEmpty);
    expect(find.text('Le journal est vide : rien à envoyer.'), findsOneWidget);
  });

  testWidgets('le journal et les plantages partent, sans sauvegarde', (pTester) async {
    final vLink = MemoryPcLink();
    noteActivity('test', 'une ligne');
    final vCrash = CrashLog()..record(StateError('x'), StackTrace.current, fixedNow);
    await open(pTester, pLink: vLink, pCrash: vCrash, pStore: MemoryPcBridgeStore(_ready));

    await pTester.tap(find.byKey(const Key('settings-send-log')));
    await pTester.pumpAndSettle();

    expect(vLink.sent.keys, [
      'jalon-journal-20261206-100000.txt',
      'jalon-journal-erreurs-20261206-100000.txt',
      'jalon-rapport-20261206-100000.txt',
      'jalon-etat-20261206-100000.txt',
      'jalon-plantages-20261206-100000.txt',
    ]);
    expect(find.text('5 fichiers déposés sur le PC.'), findsOneWidget);
  });

  testWidgets('un dépôt refusé arrête l\'envoi et le dit', (pTester) async {
    final vLink = MemoryPcLink(refuseFrom: 0);
    noteActivity('test', 'une ligne');
    await open(pTester, pLink: vLink, pStore: MemoryPcBridgeStore(_ready));

    await pTester.tap(find.byKey(const Key('settings-send-log')));
    await pTester.pumpAndSettle();

    expect(vLink.sent, isEmpty);
    expect(find.textContaining('Dépôt arrêté'), findsOneWidget);
  });

  testWidgets('sans donnée, le jeu d\'exemples se propose, puis disparaît une fois ajouté', (
    pTester,
  ) async {
    await open(pTester, pLink: MemoryPcLink());

    expect(find.byKey(const Key('settings-demo')), findsOneWidget);

    await pTester.tap(find.byKey(const Key('settings-demo')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('settings-demo')), findsNothing);
  });

  testWidgets('Tout effacer demande d\'écrire le mot, puis vide les éléments', (pTester) async {
    final vItems = ItemsController(MemoryItemStore([sampleSubscription()]), clock: () => fixedNow);
    await vItems.load();
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setRawSetting('taxRate', 7.5);
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(SettingsScreen(items: vItems, settings: vSettings)));

    await pTester.tap(find.byKey(const Key('settings-erase')));
    await pTester.pumpAndSettle();
    expect(pTester.widget<FilledButton>(find.byKey(const Key('erase-confirm'))).onPressed, isNull);

    await pTester.enterText(find.byKey(const Key('erase-word')), 'efface');
    await pTester.pump();
    expect(pTester.widget<FilledButton>(find.byKey(const Key('erase-confirm'))).onPressed, isNull);

    await pTester.enterText(find.byKey(const Key('erase-word')), 'effacer');
    await pTester.pump();
    await pTester.tap(find.byKey(const Key('erase-confirm')));
    await pTester.pumpAndSettle();

    expect(vItems.allItems, isEmpty);
    expect(vSettings.rawSetting('taxRate'), isNull);
    expect(find.text('Tout est effacé.'), findsOneWidget);
  });

  testWidgets('Tout effacer annulé ne touche à rien', (pTester) async {
    final vItems = ItemsController(MemoryItemStore([sampleSubscription()]), clock: () => fixedNow);
    await vItems.load();
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(SettingsScreen(items: vItems, settings: vSettings)));

    await pTester.tap(find.byKey(const Key('settings-erase')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('erase-cancel')));
    await pTester.pumpAndSettle();

    expect(vItems.allItems, hasLength(1));
  });
}
