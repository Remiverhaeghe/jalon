import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/ui/home_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

Future<void> _open(WidgetTester pTester, int pYearsAgo, int pLife) async {
  final vItems = ItemsController(
    MemoryItemStore([
      JalonItem(
        id: 'w',
        family: DueFamily.warranty,
        name: 'Lave-linge',
        purchased: DateTime(fixedNow.year - pYearsAgo, fixedNow.month, 1),
        warrantyMonths: 240,
        lifeYears: pLife,
      ),
    ]),
    clock: () => fixedNow,
  );
  await vItems.load();
  pTester.view.physicalSize = const Size(800, 3200);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await pTester.pumpWidget(localized(HomeScreen(items: vItems)));
  await pTester.tap(find.text('Lave-linge').first);
  await pTester.pumpAndSettle();
}

void main() {
  testWidgets('une fin de vie dépassée est signalée sur la fiche', (pTester) async {
    await _open(pTester, 12, 10);

    expect(find.text('Fin de vie prévue'), findsOneWidget);
    expect(find.textContaining('dépassée'), findsOneWidget);
  });

  testWidgets('une fin de vie dans l\'année invite à penser au remplacement', (pTester) async {
    await _open(pTester, 9, 10);

    expect(find.textContaining('dans moins d\'un an'), findsOneWidget);
  });

  testWidgets('une fin de vie lointaine ne montre que la date', (pTester) async {
    await _open(pTester, 1, 15);

    expect(find.text('Fin de vie prévue'), findsOneWidget);
    expect(find.textContaining('dépassée'), findsNothing);
    expect(find.textContaining('dans moins d\'un an'), findsNothing);
  });
}
