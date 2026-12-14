import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/ui/costs_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  testWidgets('les contrats sont listés avec le total par an', (pTester) async {
    final vItems = ItemsController(MemoryItemStore([sampleSubscription()]), clock: () => fixedNow);
    await vItems.load();

    await pTester.pumpWidget(localized(CostsScreen(items: vItems)));

    expect(find.byKey(const Key('costs-total')), findsOneWidget);
    expect(find.byKey(Key('cost-${sampleSubscription().id}')), findsOneWidget);
    expect(find.textContaining('167,88'), findsWidgets);
  });

  testWidgets('sans abonnement chiffré, l\'écran le dit', (pTester) async {
    final vItems = ItemsController(MemoryItemStore(), clock: () => fixedNow);
    await vItems.load();

    await pTester.pumpWidget(localized(CostsScreen(items: vItems)));

    expect(find.text('Aucun abonnement avec un montant pour le moment.'), findsOneWidget);
  });
}
