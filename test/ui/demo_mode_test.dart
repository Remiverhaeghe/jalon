import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/ui/demo_mode.dart';

import '../support/localized.dart';

void main() {
  testWidgets('le bandeau dit que tout est fictif et le bouton ferme la démonstration', (
    pTester,
  ) async {
    var vClosed = 0;
    await pTester.pumpWidget(
      localized(
        DemoFrame(
          onClose: () => vClosed++,
          child: const Center(child: Text('contenu')),
        ),
      ),
    );

    expect(find.text('Démonstration · données fictives'), findsOneWidget);
    expect(find.text('contenu'), findsOneWidget);
    await pTester.tap(find.byKey(const Key('demo-close')));
    expect(vClosed, 1);
  });

  testWidgets('ouvrir la démonstration ne touche pas aux vraies données', (pTester) async {
    final vStore = MemoryItemStore();
    final vReal = ItemsController(vStore);
    await vReal.load();
    late BuildContext vContext;
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(
      localized(
        Builder(
          builder: (pContext) {
            vContext = pContext;

            return const SizedBox.shrink();
          },
        ),
      ),
    );

    final vOpened = openDemo(vContext, clock: () => DateTime(2026, 12, 29));
    await pTester.pump(const Duration(milliseconds: 500));
    await pTester.pump(const Duration(milliseconds: 500));

    expect(find.byKey(const Key('demo-banner')), findsOneWidget);
    expect(vReal.allItems, isEmpty);
    expect(vStore.saved, isEmpty);

    await pTester.tap(find.byKey(const Key('demo-close')));
    await pTester.pumpAndSettle();
    await vOpened;
    expect(find.byKey(const Key('demo-banner')), findsNothing);
  });
}
