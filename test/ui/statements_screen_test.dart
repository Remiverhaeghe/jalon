import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/storage/file_sharer.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/pdf_text.dart';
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

Uint8List _bytes(String pText) => Uint8List.fromList(utf8.encode(pText));

Uint8List _pdf() => Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2d, 0x31]);

Future<ItemsController> _open(
  WidgetTester pTester,
  BytesFilePicker pPick, {
  PdfTextReader? pReader,
}) async {
  final vItems = ItemsController(MemoryItemStore([]), clock: () => fixedNow);
  await vItems.load();
  pTester.view.physicalSize = const Size(800, 3200);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await pTester.pumpWidget(
    localized(
      StatementsScreen(
        items: vItems,
        pickFile: pPick,
        pdfReader: pReader ?? (_) => throw StateError('pas de PDF'),
      ),
    ),
  );

  return vItems;
}

void main() {
  testWidgets('un relevé CSV : familles et paiement qui revient', (pTester) async {
    await _open(pTester, () async => _bytes(_csv()));
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();

    expect(find.text('Dépenses par famille'), findsOneWidget);
    expect(find.textContaining('Courses'), findsOneWidget);
    expect(find.text('Streaming test'), findsOneWidget);
    expect(find.byKey(const Key('add-streaming test#1349')), findsOneWidget);
  });

  testWidgets('ajouter le paiement crée un abonnement', (pTester) async {
    final vItems = await _open(pTester, () async => _bytes(_csv()));
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('add-streaming test#1349')));
    await pTester.pumpAndSettle();

    expect(vItems.items.single.name, 'Streaming test');
    expect(vItems.items.single.amountCents, 1349);
    expect(find.text('Ajouté'), findsOneWidget);
    expect(find.byKey(const Key('add-streaming test#1349')), findsNothing);
  });

  testWidgets('un PDF est lu par l\'extracteur puis analysé', (pTester) async {
    final vText = [
      '${' ' * 184}Débit EUROS${' ' * 15}Crédit EUROS',
      ['${' ' * 47}03/11/2026 03/11/2026 PRLV SEPA Fibre Test'.padRight(194), '29,99'].join(),
    ].join('\n');
    await _open(pTester, () async => _pdf(), pReader: (_) => vText);
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();

    expect(find.text('Dépenses par famille'), findsOneWidget);
  });

  testWidgets('un PDF illisible donne un message', (pTester) async {
    await _open(pTester, () async => _pdf());
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();

    expect(find.textContaining('Ce PDF'), findsOneWidget);
    expect(find.text('Dépenses par famille'), findsNothing);
  });

  testWidgets('fichier sans opération reconnue', (pTester) async {
    await _open(pTester, () async => _bytes('rien;de;bon'));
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
