import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/pc_bridge.dart';
import 'package:jalon/net/sync_link.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/pc_bridge_store.dart';
import 'package:jalon/ui/backup_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

class _KeptSync implements SyncLink {
  String? held;

  @override
  Future<String?> fetch(PcBridge pBridge) async => held;

  @override
  Future<void> store(PcBridge pBridge, String pSealed) async => held = pSealed;
}

void main() {
  testWidgets('Synchroniser dépose la version chiffrée sur le PC et le dit', (pTester) async {
    final vItems = ItemsController(MemoryItemStore([sampleSubscription()]), clock: () => fixedNow);
    await vItems.load();
    final vLink = _KeptSync();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(
      localized(
        BackupScreen(
          items: vItems,
          sealIterations: 1000,
          pcBridge: MemoryPcBridgeStore(
            const PcBridge(host: '192.168.1.20', token: 'jeton-fictif'),
          ),
          syncLink: vLink,
        ),
      ),
    );

    await pTester.ensureVisible(find.byKey(const Key('backup-sync')));
    await pTester.tap(find.byKey(const Key('backup-sync')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('passphrase')), 'phrase-de-synchro');
    await pTester.tap(find.byKey(const Key('passphrase-ok')));
    await pTester.pumpAndSettle();

    expect(vLink.held, isNotNull);
    expect(find.textContaining('Le PC a la version fusionnée'), findsOneWidget);
  });
}
