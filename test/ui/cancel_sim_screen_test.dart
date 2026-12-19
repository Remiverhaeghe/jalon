import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/ui/cancel_sim_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  testWidgets('cocher un abonnement donne l\'économie et la date d\'arrêt', (pTester) async {
    final vItems = ItemsController(
      MemoryItemStore([sampleSubscription(pNoticeDays: 10)]),
      clock: () => fixedNow,
    );
    await vItems.load();

    await pTester.pumpWidget(localized(CancelSimScreen(items: vItems)));
    expect(find.byKey(const Key('cancel-sim-pick')), findsOneWidget);
    expect(find.byKey(const Key('cancel-sim-result')), findsNothing);

    await pTester.tap(find.byKey(const Key('cancel-sim-a')));
    await pTester.pump();

    expect(find.byKey(const Key('cancel-sim-result')), findsOneWidget);
    expect(find.textContaining('Économie par an : 167,88'), findsOneWidget);
    expect(find.textContaining('Sur dix ans'), findsOneWidget);
    expect(find.textContaining('Arrêt le'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('cancel-sim-a')));
    await pTester.pump();
    expect(find.byKey(const Key('cancel-sim-result')), findsNothing);
  });

  testWidgets('sans abonnement chiffré, l\'écran le dit', (pTester) async {
    final vItems = ItemsController(MemoryItemStore(), clock: () => fixedNow);
    await vItems.load();

    await pTester.pumpWidget(localized(CancelSimScreen(items: vItems)));

    expect(find.text('Aucun abonnement avec un montant à simuler.'), findsOneWidget);
  });
}
