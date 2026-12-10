import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/ui/calendar_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

Future<void> open(WidgetTester pTester, MemoryItemStore pStore) async {
  final vItems = ItemsController(pStore, clock: () => fixedNow);
  await vItems.load();
  await pTester.pumpWidget(localized(CalendarScreen(items: vItems)));
}

void main() {
  testWidgets('le calendrier s\'ouvre sur le mois courant, au jour d\'aujourd\'hui', (
    pTester,
  ) async {
    await open(pTester, MemoryItemStore());

    expect(find.text('Calendrier'), findsOneWidget);
    expect(find.text('décembre 2026'), findsOneWidget);
    expect(find.text('Rien ce jour-là'), findsOneWidget);
    expect(find.textContaining('dimanche 6 décembre 2026'), findsOneWidget);
  });

  testWidgets('toucher un jour détaille ses échéances', (pTester) async {
    await open(pTester, MemoryItemStore([sampleSubscription(), sampleWarranty()]));
    expect(find.text('Streaming test'), findsNothing);

    await pTester.tap(find.text('20'));
    await pTester.pumpAndSettle();

    expect(find.text('Streaming test'), findsOneWidget);
    expect(find.text('Lave-linge test'), findsOneWidget);
    expect(find.text('Rien ce jour-là'), findsNothing);
  });

  testWidgets('chaque jour décrit ses échéances aux lecteurs d\'écran', (pTester) async {
    await open(pTester, MemoryItemStore([sampleSubscription()]));

    expect(
      find.byWidgetPredicate(
        (pWidget) =>
            pWidget is Semantics &&
            (pWidget.properties.label ?? '').endsWith('1 échéance') &&
            (pWidget.properties.label ?? '').contains('20 décembre 2026'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('les flèches changent de mois, et le suivant montre les renouvellements à venir', (
    pTester,
  ) async {
    await open(pTester, MemoryItemStore([sampleSubscription()]));

    await pTester.tap(find.byTooltip('Mois suivant'));
    await pTester.pumpAndSettle();
    expect(find.text('janvier 2027'), findsOneWidget);
    await pTester.tap(find.text('20'));
    await pTester.pumpAndSettle();
    expect(find.text('Streaming test'), findsOneWidget);

    await pTester.tap(find.byTooltip('Mois précédent'));
    await pTester.tap(find.byTooltip('Mois précédent'));
    await pTester.pumpAndSettle();
    expect(find.text('novembre 2026'), findsOneWidget);
  });
}
