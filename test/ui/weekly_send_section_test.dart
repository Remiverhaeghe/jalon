import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/backup.dart';
import 'package:jalon/logic/recovery_crypto.dart';
import 'package:jalon/logic/weekly_send.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/pc_bridge_store.dart';
import 'package:jalon/storage/text_clipboard.dart';
import 'package:jalon/storage/weekly_send_store.dart';
import 'package:jalon/ui/backup_screen.dart';
import 'package:jalon/ui/weekly_send_section.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

Future<void> settle(WidgetTester pTester) async {
  for (var vTurn = 0; vTurn < 20; vTurn++) {
    await pTester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await pTester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('activer montre la clé une seule fois et ne garde que la clé publique', (
    pTester,
  ) async {
    final vStore = MemoryWeeklySendStore();
    await pTester.pumpWidget(localized(Scaffold(body: WeeklySendSection(store: vStore))));
    await settle(pTester);
    expect(find.text('Aucun envoi pour l\'instant.'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('weekly-send')));
    await settle(pTester);
    final vShown = (pTester.widget<SelectableText>(find.byKey(const Key('weekly-key'))).data)!;
    await pTester.tap(find.byKey(const Key('weekly-key-copy')));
    await pTester.pump();
    await pTester.tap(find.byKey(const Key('weekly-key-done')));
    await settle(pTester);

    expect(vStore.saved.isReady, isTrue);
    final vRecovery = vShown.replaceAll(' ', '');
    expect(vStore.saved.publicKey, await pTester.runAsync(() => publicKeyOf(vRecovery)));
    expect(vStore.saved.publicKey, isNot(vRecovery));
    expect(find.byKey(const Key('weekly-key')), findsNothing);

    await pTester.tap(find.byKey(const Key('weekly-send')));
    await settle(pTester);
    expect(vStore.saved.isReady, isFalse);
    expect(vStore.saved.publicKey, isEmpty);
  });

  testWidgets('le dernier envoi s\'affiche', (pTester) async {
    final vStore = MemoryWeeklySendStore(
      WeeklySend(enabled: true, publicKey: 'x', lastSent: DateTime(2026, 12, 11)),
    );
    await pTester.pumpWidget(localized(Scaffold(body: WeeklySendSection(store: vStore))));
    await settle(pTester);

    expect(find.byKey(const Key('weekly-send-last')), findsOneWidget);
    expect(find.textContaining('Dernier envoi'), findsOneWidget);
  });

  testWidgets('une sauvegarde de l\'envoi hebdomadaire se restaure avec la clé de récupération', (
    pTester,
  ) async {
    final vItems = ItemsController(MemoryItemStore([sampleSubscription()]), clock: () => fixedNow);
    await vItems.load();
    final vKeys = (await pTester.runAsync(newRecoveryKeys))!;
    final vSealed = (await pTester.runAsync(
      () => encryptForRecovery(
        jsonEncode({
          'items': exportBackup([sampleSubscription()], fixedNow),
        }),
        vKeys.publicKey,
      ),
    ))!;
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(
      localized(
        BackupScreen(
          items: vItems,
          clipboard: MemoryClipboard(vSealed),
          pcBridge: MemoryPcBridgeStore(),
          weeklySend: MemoryWeeklySendStore(),
        ),
      ),
    );
    await settle(pTester);

    await pTester.tap(find.text('Restaurer depuis le presse-papiers'));
    await settle(pTester);
    await pTester.enterText(find.byKey(const Key('recovery-key-field')), 'mauvaise clé');
    await pTester.tap(find.byKey(const Key('recovery-key-ok')));
    await settle(pTester);
    expect(find.text('Mot de passe ou clé incorrect, ou fichier abîmé'), findsOneWidget);

    await pTester.tap(find.text('Restaurer depuis le presse-papiers'));
    await settle(pTester);
    await pTester.enterText(
      find.byKey(const Key('recovery-key-field')),
      recoveryKeyForReading(vKeys.recovery),
    );
    await pTester.tap(find.byKey(const Key('recovery-key-ok')));
    await settle(pTester);
    expect(find.text('Remplacer les données ?'), findsOneWidget);
  });

  testWidgets('un rond dit si le dernier envoi est à jour, en retard ou silencieux', (
    pTester,
  ) async {
    final vNow = DateTime(2026, 12, 18);
    for (final (vDays, vLevel) in [(2, 'fresh'), (10, 'late'), (30, 'silent')]) {
      final vStore = MemoryWeeklySendStore(
        WeeklySend(
          enabled: true,
          publicKey: 'cle',
          lastSent: vNow.subtract(Duration(days: vDays)),
        ),
      );
      await pTester.pumpWidget(
        localized(
          Scaffold(
            key: ValueKey(vDays),
            body: WeeklySendSection(store: vStore, now: () => vNow),
          ),
        ),
      );
      await settle(pTester);

      expect(find.byKey(Key('send-light-$vLevel')), findsOneWidget);
    }
  });

  testWidgets('sans envoi prêt, pas de rond', (pTester) async {
    await pTester.pumpWidget(
      localized(Scaffold(body: WeeklySendSection(store: MemoryWeeklySendStore()))),
    );
    await settle(pTester);

    expect(find.byKey(const Key('send-light-fresh')), findsNothing);
    expect(find.byKey(const Key('send-light-late')), findsNothing);
  });
}
