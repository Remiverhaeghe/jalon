import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/ui/warranty_year_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

Future<void> open(WidgetTester pTester, List<JalonItem> pItems) async {
  final vItems = ItemsController(
    MemoryItemStore(pItems),
    clock: () => fixedNow,
  );
  await vItems.load();
  pTester.view.physicalSize = const Size(800, 3200);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await pTester.pumpWidget(localized(WarrantyYearScreen(items: vItems)));
  await pTester.pumpAndSettle();
}

void main() {
  testWidgets('une garantie qui finit cette année est listée avec ses jours restants', (
    pTester,
  ) async {
    await open(pTester, [sampleWarranty()]);

    expect(find.byKey(const Key('warranty-w')), findsOneWidget);
    expect(find.text('14 j'), findsOneWidget);
    expect(find.byKey(const Key('warranty-empty')), findsNothing);
  });

  testWidgets('sans garantie, l\'écran le dit, et l\'année précédente se consulte', (pTester) async {
    await open(pTester, [sampleSubscription()]);

    expect(find.byKey(const Key('warranty-empty')), findsOneWidget);
    await pTester.tap(find.byKey(const Key('warranty-previous')));
    await pTester.pump();
    expect(find.text('Année 2025'), findsOneWidget);
  });
}
