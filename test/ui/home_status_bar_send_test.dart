import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/weekly_send.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/weekly_send_store.dart';
import 'package:jalon/ui/home_status_bar.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

Future<void> _open(WidgetTester pTester, WeeklySendStore? pStore) async {
  final vItems = ItemsController(MemoryItemStore(), clock: () => fixedNow);
  await vItems.load();
  await pTester.pumpWidget(
    localized(
      Scaffold(
        body: HomeStatusBar(items: vItems, weeklySend: pStore),
      ),
    ),
  );
  await pTester.pumpAndSettle();
}

void main() {
  testWidgets('envoi prêt et ancien : une pastille orange avec les jours', (pTester) async {
    await _open(
      pTester,
      MemoryWeeklySendStore(
        WeeklySend(
          enabled: true,
          publicKey: 'cle',
          lastSent: fixedNow.subtract(const Duration(days: 10)),
        ),
      ),
    );

    expect(find.byKey(const Key('status-send')), findsOneWidget);
    expect(find.text('Envoi au PC'), findsOneWidget);
    expect(
      find.descendant(of: find.byKey(const Key('status-send')), matching: find.text('10')),
      findsOneWidget,
    );
  });

  testWidgets('envoi non réglé : pas de pastille', (pTester) async {
    await _open(pTester, MemoryWeeklySendStore());

    expect(find.byKey(const Key('status-send')), findsNothing);
  });

  testWidgets('sans réglage d\'envoi, pas de pastille non plus', (pTester) async {
    await _open(pTester, null);

    expect(find.byKey(const Key('status-send')), findsNothing);
  });
}
