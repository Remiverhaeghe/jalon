import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/ui/tour_screen.dart';

import '../support/localized.dart';

void main() {
  testWidgets('la visite se parcourt en cinq écrans puis se termine', (pTester) async {
    await pTester.pumpWidget(
      localized(
        Builder(
          builder: (pContext) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(pContext).push(
                MaterialPageRoute<void>(builder: (_) => const TourScreen()),
              ),
              child: const Text('ouvrir'),
            ),
          ),
        ),
      ),
    );
    await pTester.tap(find.text('ouvrir'));
    await pTester.pumpAndSettle();

    expect(find.text('Ajouter un élément'), findsOneWidget);
    expect(find.text('1 sur 5'), findsOneWidget);

    for (var vStep = 0; vStep < 4; vStep++) {
      await pTester.tap(find.byKey(const Key('tour-next')));
      await pTester.pumpAndSettle();
    }

    expect(find.text('Ta vie privée'), findsOneWidget);
    expect(find.text('5 sur 5'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('tour-back')));
    await pTester.pumpAndSettle();
    expect(find.text('Papiers et démarches'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('tour-next')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('tour-done')));
    await pTester.pumpAndSettle();

    expect(find.byType(TourScreen), findsNothing);
  });
}
