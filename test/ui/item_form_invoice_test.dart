import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/proof_store.dart';
import 'package:jalon/ui/item_form_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

const _facture = '''
Plomberie Exemple
Facture n° 2026-0042
Date : 14/11/2026
Total TTC                149,90 €
''';

Future<MemoryProofStore> open(WidgetTester pTester, DueFamily pFamily, {String? pText}) async {
  final vProofs = MemoryProofStore()..text = pText;
  final vItems = ItemsController(MemoryItemStore([]), proofs: vProofs, clock: () => fixedNow);
  await vItems.load();
  pTester.view.physicalSize = const Size(800, 3200);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await pTester.pumpWidget(localized(ItemFormScreen(items: vItems, family: pFamily)));

  return vProofs;
}

Future<void> fillFrom(WidgetTester pTester, Key pSource) async {
  await pTester.tap(find.byKey(const Key('invoice-fill')));
  await pTester.pumpAndSettle();
  await pTester.tap(find.byKey(pSource));
  await pTester.pumpAndSettle();
}

void main() {
  testWidgets('un abonnement prend le fournisseur et le montant de la facture', (pTester) async {
    final vProofs = await open(pTester, DueFamily.subscription, pText: _facture);

    await fillFrom(pTester, const Key('fill-gallery'));

    expect(vProofs.sources, [ProofSource.gallery]);
    expect(find.text('Plomberie Exemple'), findsOneWidget);
    expect(find.text('149,90'), findsOneWidget);
    expect(find.textContaining('Rempli d\'après la facture'), findsOneWidget);
  });

  testWidgets('un courrier d\'abonnement donne aussi le préavis', (pTester) async {
    await open(
      pTester,
      DueFamily.subscription,
      pText: '$_facture\nRésiliation avec un préavis de 2 mois, reconduction tacite.',
    );

    await fillFrom(pTester, const Key('fill-camera'));

    expect(find.text('60'), findsWidgets);
    expect(find.textContaining('reconduction'), findsWidgets);
  });

  testWidgets('une garantie prend la date d\'achat et le fournisseur en note', (pTester) async {
    await open(pTester, DueFamily.warranty, pText: _facture);

    await fillFrom(pTester, const Key('fill-camera'));

    expect(find.text('14 novembre 2026'), findsOneWidget);
    expect(find.text('Plomberie Exemple'), findsOneWidget);
    expect(find.text('149,90'), findsOneWidget);
  });

  testWidgets('une photo sans texte lisible ne change rien et le dit', (pTester) async {
    await open(pTester, DueFamily.upkeep);

    await fillFrom(pTester, const Key('fill-camera'));

    expect(find.textContaining('Rien de lisible'), findsOneWidget);
  });

  testWidgets('renoncer au choix de la photo ne lit rien', (pTester) async {
    final vProofs = await open(pTester, DueFamily.subscription, pText: _facture);

    await pTester.tap(find.byKey(const Key('invoice-fill')));
    await pTester.pumpAndSettle();
    await pTester.tapAt(const Offset(10, 10));
    await pTester.pumpAndSettle();

    expect(vProofs.sources, isEmpty);
    expect(find.text('Plomberie Exemple'), findsNothing);
  });

  testWidgets('sans stockage des photos (version web), le bouton n\'apparaît pas', (pTester) async {
    final vItems = ItemsController(MemoryItemStore([]), clock: () => fixedNow);
    await vItems.load();
    await pTester.pumpWidget(localized(ItemFormScreen(items: vItems, family: DueFamily.warranty)));

    expect(find.byKey(const Key('invoice-fill')), findsNothing);
  });

  testWidgets('un contrat PDF remplit le préavis et la note d\'engagement', (pTester) async {
    final vProofs = await open(
      pTester,
      DueFamily.subscription,
      pText: 'Durée initiale de 24 mois, reconduit tacitement. Préavis de 2 mois.',
    );

    await pTester.tap(find.byKey(const Key('contract-fill')));
    await pTester.pumpAndSettle();

    expect(vProofs.sources, [ProofSource.pdf]);
    expect(find.text('60'), findsOneWidget);
    expect(find.textContaining('Engagement : 24 mois · reconduction tacite'), findsOneWidget);
    expect(find.textContaining('Rempli d\'après le contrat'), findsOneWidget);
  });

  testWidgets('un contrat sans rien de lisible le dit', (pTester) async {
    await open(pTester, DueFamily.subscription, pText: 'Courrier sans rapport.');

    await pTester.tap(find.byKey(const Key('contract-fill')));
    await pTester.pumpAndSettle();

    expect(find.textContaining('Rien de lisible dans ce contrat'), findsOneWidget);
  });

  testWidgets('le bouton contrat n\'existe que pour un abonnement', (pTester) async {
    await open(pTester, DueFamily.warranty);

    expect(find.byKey(const Key('contract-fill')), findsNothing);
  });

  testWidgets('l\'heure du rappel se choisit pour l\'élément, par défaut celle des réglages', (
    pTester,
  ) async {
    await open(pTester, DueFamily.subscription);
    await pTester.scrollUntilVisible(
      find.byKey(const Key('item-hour-18')),
      200,
      scrollable: find.byType(Scrollable).first,
    );

    expect(pTester.widget<ChoiceChip>(find.byKey(const Key('item-hour-default'))).selected, isTrue);

    await pTester.tap(find.byKey(const Key('item-hour-18')));
    await pTester.pump();

    expect(pTester.widget<ChoiceChip>(find.byKey(const Key('item-hour-18'))).selected, isTrue);
    expect(
      pTester.widget<ChoiceChip>(find.byKey(const Key('item-hour-default'))).selected,
      isFalse,
    );
  });

  testWidgets('les raccourcis de travaux règlent la durée de la garantie', (pTester) async {
    await open(pTester, DueFamily.warranty);

    await pTester.tap(find.byKey(const Key('warranty-decennial')));
    await pTester.pump();
    expect(find.text('120'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('warranty-biennial')));
    await pTester.pump();
    expect(find.text('24'), findsOneWidget);
  });
}
