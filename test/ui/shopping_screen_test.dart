import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/text_clipboard.dart';
import 'package:jalon/ui/shopping_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

Future<MemoryClipboard> open(WidgetTester pTester, List<JalonItem> pItems) async {
  final vItems = ItemsController(MemoryItemStore(pItems), clock: () => fixedNow);
  await vItems.load();
  final vClipboard = MemoryClipboard();
  await pTester.pumpWidget(localized(ShoppingScreen(items: vItems, clipboard: vClipboard)));
  await pTester.pumpAndSettle();

  return vClipboard;
}

void main() {
  testWidgets('les fournitures des entretiens proches se listent et se copient', (pTester) async {
    final vClipboard = await open(pTester, [
      JalonItem(
        id: 'a',
        family: DueFamily.upkeep,
        name: 'Chaudière test',
        remindDays: const [7],
        everyMonths: 12,
        supplies: 'Filtre\nJoint',
        history: [DoneEntry(date: DateTime(2025, 11, 1))],
      ),
    ]);

    expect(find.byKey(const Key('shopping-a')), findsOneWidget);
    expect(find.text('Chaudière test · en retard'), findsOneWidget);
    expect(find.text('Filtre'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('shopping-copy')));
    await pTester.pumpAndSettle();

    expect(vClipboard.text, 'Chaudière test\n- Filtre\n- Joint');
    expect(find.text('Liste copiée.'), findsOneWidget);
  });

  testWidgets('sans fourniture, l\'écran explique comment en ajouter', (pTester) async {
    await open(pTester, [sampleUpkeep()]);

    expect(find.textContaining('Aucune fourniture'), findsOneWidget);
    expect(find.byKey(const Key('shopping-copy')), findsNothing);
  });
}
