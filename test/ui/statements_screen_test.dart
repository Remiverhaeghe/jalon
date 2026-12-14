import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/storage/file_sharer.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/ui/statements_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

String _csv() {
  final vRows = ['Date;Libellé;Montant'];
  for (var vMonth = 8; vMonth <= 11; vMonth++) {
    vRows.add('05/$vMonth/2026;PRLV SEPA Streaming Test;-13,49');
    vRows.add('10/$vMonth/2026;CARTE Carrefour Test;-${40 + vMonth},00');
  }
  vRows.add('01/11/2026;VIR Salaire Test;2100,00');

  return vRows.join('\n');
}

Future<ItemsController> _open(WidgetTester pTester, TextFilePicker pPick) async {
  final vItems = ItemsController(MemoryItemStore([]), clock: () => fixedNow);
  await vItems.load();
  pTester.view.physicalSize = const Size(800, 3200);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await pTester.pumpWidget(localized(StatementsScreen(items: vItems, pickFile: pPick)));

  return vItems;
}

void main() {
  testWidgets('un relevé CSV : familles et paiement qui revient', (pTester) async {
    await _open(pTester, () async => _csv());
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();

    expect(find.text('Dépenses par famille'), findsOneWidget);
    expect(find.textContaining('Courses'), findsOneWidget);
    expect(find.text('Streaming test'), findsOneWidget);
    expect(find.byKey(const Key('add-streaming test')), findsOneWidget);
  });

  testWidgets('ajouter le paiement crée un abonnement', (pTester) async {
    final vItems = await _open(pTester, () async => _csv());
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('add-streaming test')));
    await pTester.pumpAndSettle();

    expect(vItems.items.single.name, 'Streaming test');
    expect(vItems.items.single.amountCents, 1349);
    expect(find.text('Ajouté'), findsOneWidget);
    expect(find.byKey(const Key('add-streaming test')), findsNothing);
  });

  testWidgets('un PDF est refusé poliment', (pTester) async {
    await _open(pTester, () async => '%PDF-1.7 ...');
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();

    expect(find.textContaining('PDF'), findsWidgets);
    expect(find.text('Dépenses par famille'), findsNothing);
  });

  testWidgets('fichier sans opération reconnue', (pTester) async {
    await _open(pTester, () async => 'rien;de;bon');
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();

    expect(find.text('Aucune opération reconnue dans ce fichier.'), findsOneWidget);
  });

  testWidgets('choix annulé : rien ne change', (pTester) async {
    await _open(pTester, () async => null);
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();

    expect(find.text('Dépenses par famille'), findsNothing);
  });
}
