import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/ui/renewal_timeline_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  Future<void> open(WidgetTester pTester, MemoryItemStore pStore) async {
    final vItems = ItemsController(pStore, clock: () => fixedNow);
    await vItems.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(RenewalTimelineScreen(items: vItems)));
  }

  testWidgets('chaque ligne montre un feu, la démarche et les jours', (pTester) async {
    await open(pTester, MemoryItemStore([sampleSubscription(), sampleWarranty()]));

    expect(find.byKey(const Key('renewal-tier-a-urgent')), findsOneWidget);
    expect(find.text('Streaming test'), findsOneWidget);
    expect(find.text('Lave-linge test'), findsOneWidget);
    expect(find.text('Vérifier le prix avant le renouvellement'), findsOneWidget);
    expect(find.text('14 j'), findsWidgets);
  });

  testWidgets('sans échéance, l\'écran le dit', (pTester) async {
    await open(pTester, MemoryItemStore());

    expect(find.byKey(const Key('renewal-empty')), findsOneWidget);
  });
}
