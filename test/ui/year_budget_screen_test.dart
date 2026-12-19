import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/ui/year_budget_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

JalonItem insurance() => JalonItem(
  id: 'ins',
  family: DueFamily.subscription,
  name: 'Assurance habitation',
  amountCents: 60000,
  period: BillingPeriod.yearly,
  renewal: DateTime(2026, 12, 20),
);

Future<void> open(WidgetTester pTester, List<JalonItem> pItems) async {
  final vItems = ItemsController(MemoryItemStore(pItems), clock: () => fixedNow);
  await vItems.load();
  pTester.view.physicalSize = const Size(800, 3200);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await pTester.pumpWidget(localized(YearBudgetScreen(items: vItems)));
  await pTester.pumpAndSettle();
}

void main() {
  testWidgets('sans grosse dépense, l\'écran explique d\'où elles viennent', (pTester) async {
    await open(pTester, [sampleSubscription()]);

    expect(find.textContaining('Aucune grosse dépense'), findsOneWidget);
    expect(find.byKey(const Key('budget-total')), findsNothing);
  });

  testWidgets('une assurance annuelle donne le total, la mise de côté et le mois', (pTester) async {
    await open(pTester, [insurance()]);

    expect(find.text('Année 2026'), findsOneWidget);
    expect(find.textContaining('600,00'), findsWidgets);
    expect(find.textContaining('50,00'), findsOneWidget);
    expect(find.byKey(const Key('budget-remaining')), findsOneWidget);
    expect(find.byKey(const Key('budget-month-12')), findsOneWidget);
    expect(find.text('Assurance habitation'), findsOneWidget);
  });

  testWidgets('l\'année suivante garde la dépense sans reste à payer du mois', (pTester) async {
    await open(pTester, [insurance()]);

    await pTester.tap(find.byKey(const Key('budget-next')));
    await pTester.pumpAndSettle();

    expect(find.text('Année 2027'), findsOneWidget);
    expect(find.byKey(const Key('budget-month-12')), findsOneWidget);

    await pTester.tap(find.byKey(const Key('budget-previous')));
    await pTester.tap(find.byKey(const Key('budget-previous')));
    await pTester.pumpAndSettle();

    expect(find.text('Année 2025'), findsOneWidget);
    expect(find.byKey(const Key('budget-month-12')), findsOneWidget);
  });
}
