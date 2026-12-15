import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/storage/file_sharer.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/proof_store.dart';
import 'package:jalon/ui/home_screen.dart';
import 'package:jalon/ui/item_detail_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

Future<ItemsController> open(
  WidgetTester pTester,
  MemoryProofStore pProofs, [
  List<JalonItem>? pSeed,
]) async {
  final vItems = ItemsController(
    MemoryItemStore(pSeed ?? [sampleSubscription()]),
    proofs: pProofs,
    clock: () => fixedNow,
  );
  await vItems.load();
  pTester.view.physicalSize = const Size(800, 3200);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await pTester.pumpWidget(localized(HomeScreen(items: vItems)));
  await pTester.tap(find.text('Streaming test').first);
  await pTester.pumpAndSettle();

  return vItems;
}

void main() {
  _pdfTests();
  invoiceTests();

  testWidgets('ajouter une photo propose l\'appareil photo et la galerie', (pTester) async {
    final vProofs = MemoryProofStore();
    final vItems = await open(pTester, vProofs);
    expect(find.text('Facture ou notice'), findsOneWidget);

    await pTester.tap(find.text('Ajouter une photo'));
    await pTester.pumpAndSettle();
    expect(find.text('Prendre une photo'), findsOneWidget);
    expect(find.text('Choisir dans la galerie'), findsOneWidget);
    await pTester.tap(find.text('Choisir dans la galerie'));
    await pTester.pumpAndSettle();

    expect(vProofs.sources, [ProofSource.gallery]);
    expect(vItems.byId('a')!.proof, 'photo.jpg');
    expect(find.text('Remplacer la photo'), findsOneWidget);
    expect(find.bySemanticsLabel('Ouvrir la photo en grand'), findsOneWidget);
  });

  testWidgets('la miniature s\'ouvre en grand', (pTester) async {
    final vProofs = MemoryProofStore()..names.add('a.jpg');
    await open(pTester, vProofs, [sampleSubscription().copyWith(proof: 'a.jpg')]);

    await pTester.tap(find.bySemanticsLabel('Ouvrir la photo en grand'));
    await pTester.pumpAndSettle();

    expect(find.byType(InteractiveViewer), findsOneWidget);
  });

  testWidgets('retirer la photo efface le fichier et la mention', (pTester) async {
    final vProofs = MemoryProofStore()..names.add('a.jpg');
    final vItems = await open(pTester, vProofs, [sampleSubscription().copyWith(proof: 'a.jpg')]);

    await pTester.tap(find.text('Retirer la photo'));
    await pTester.pumpAndSettle();

    expect(vItems.byId('a')!.proof, isNull);
    expect(vProofs.removed, ['a.jpg']);
    expect(find.text('Ajouter une photo'), findsOneWidget);
  });

  testWidgets('une photo absente de ce téléphone le dit, sans planter', (pTester) async {
    await open(pTester, MemoryProofStore(), [sampleSubscription().copyWith(proof: 'perdue.jpg')]);

    expect(find.text('La photo n\'est plus sur ce téléphone.'), findsOneWidget);
    expect(find.text('Retirer la photo'), findsOneWidget);
  });

  testWidgets('renoncer à la photo ne change rien', (pTester) async {
    final vItems = await open(pTester, MemoryProofStore(next: null));

    await pTester.tap(find.text('Ajouter une photo'));
    await pTester.pumpAndSettle();
    await pTester.tap(find.text('Prendre une photo'));
    await pTester.pumpAndSettle();

    expect(vItems.byId('a')!.proof, isNull);
    expect(find.text('Ajouter une photo'), findsOneWidget);
  });
}

void _pdfTests() {
  testWidgets('importer un PDF le joint, et Ouvrir le PDF l\'envoie à une autre appli', (
    pTester,
  ) async {
    final vProofs = MemoryProofStore(next: 'a-1.pdf');
    final vItems = ItemsController(
      MemoryItemStore([sampleSubscription()]),
      proofs: vProofs,
      clock: () => fixedNow,
    );
    await vItems.load();
    final vSharer = MemoryFileSharer();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(ItemDetailScreen(items: vItems, id: 'a', sharer: vSharer)));

    await pTester.tap(find.text('Ajouter une photo'));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('proof-pdf')));
    await pTester.pumpAndSettle();

    expect(vProofs.sources, [ProofSource.pdf]);
    expect(find.text('Fichier PDF joint'), findsOneWidget);
    expect(find.text('La photo n\'est plus sur ce téléphone.'), findsNothing);

    await pTester.tap(find.text('Ouvrir le PDF'));
    await pTester.pumpAndSettle();

    expect(vSharer.sharedBytes.single.name, 'a-1.pdf');
    expect(vSharer.sharedBytes.single.mime, 'application/pdf');
  });

  testWidgets('scanner un papier de plusieurs pages le joint en PDF', (pTester) async {
    final vProofs = MemoryProofStore(next: 'a-2.pdf');
    final vItems = ItemsController(
      MemoryItemStore([sampleSubscription()]),
      proofs: vProofs,
      clock: () => fixedNow,
    );
    await vItems.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(ItemDetailScreen(items: vItems, id: 'a')));

    await pTester.tap(find.text('Ajouter une photo'));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('proof-scan')));
    await pTester.pumpAndSettle();

    expect(vProofs.sources, [ProofSource.scan]);
    expect(find.text('Fichier PDF joint'), findsOneWidget);
  });
}

void invoiceTests() {
  testWidgets('lire la facture montre ce qui a été compris puis l\'applique', (pTester) async {
    final vProofs = MemoryProofStore()
      ..names.add('a.jpg')
      ..text = 'Plomberie Exemple\nDate : 14/11/2026\nTotal TTC 149,90 €';
    final vItems = await open(pTester, vProofs, [sampleSubscription().copyWith(proof: 'a.jpg')]);

    await pTester.tap(find.byKey(const Key('invoice-read')));
    await pTester.pumpAndSettle();
    expect(find.textContaining('149,90'), findsOneWidget);
    expect(find.text('Fournisseur : Plomberie Exemple'), findsOneWidget);
    await pTester.tap(find.byKey(const Key('invoice-apply')));
    await pTester.pumpAndSettle();

    expect(vItems.byId('a')!.amountCents, 14990);
    expect(vItems.byId('a')!.note, 'Plomberie Exemple');
  });

  testWidgets('annuler laisse l\'élément intact', (pTester) async {
    final vProofs = MemoryProofStore()
      ..names.add('a.jpg')
      ..text = 'Plomberie Exemple\nTotal TTC 149,90 €';
    final vItems = await open(pTester, vProofs, [sampleSubscription().copyWith(proof: 'a.jpg')]);

    await pTester.tap(find.byKey(const Key('invoice-read')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.text('Annuler'));
    await pTester.pumpAndSettle();

    expect(vItems.byId('a')!.amountCents, 1399);
  });

  testWidgets('une photo sans texte lisible le dit', (pTester) async {
    final vProofs = MemoryProofStore()..names.add('a.jpg');
    await open(pTester, vProofs, [sampleSubscription().copyWith(proof: 'a.jpg')]);

    await pTester.tap(find.byKey(const Key('invoice-read')));
    await pTester.pumpAndSettle();

    expect(find.textContaining('Rien de lisible'), findsOneWidget);
  });
}
