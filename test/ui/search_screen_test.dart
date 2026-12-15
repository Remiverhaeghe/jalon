import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/ui/search_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

Future<void> open(
  WidgetTester pTester, {
  bool pWithPapers = true,
  MemoryProofStore? pProofs,
}) async {
  final vItems = ItemsController(
    MemoryItemStore([sampleUpkeep(), sampleSubscription()]),
    clock: () => fixedNow,
  );
  await vItems.load();
  final vPapers = PapersController(
    MemoryPaperStore(
      PaperData(
        folders: const [PaperFolder(id: 'f', name: 'Dossier test')],
        papers: [
          Paper(
            id: 'p',
            folderId: 'f',
            kind: PaperKind.payslip,
            period: DateTime(2026, 9),
            proof: 'paie.jpg',
          ),
        ],
        todos: const [PaperTodo(id: 't', folderId: 'f', kind: TodoKind.pay, title: 'Facture test')],
      ),
    ),
    proofs: pProofs,
    clock: () => fixedNow,
  );
  await vPapers.load();
  pTester.view.physicalSize = const Size(800, 3200);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await pTester.pumpWidget(
    localized(SearchScreen(items: vItems, papers: pWithPapers ? vPapers : null)),
  );
}

Future<void> type(WidgetTester pTester, String pText) async {
  await pTester.enterText(find.byKey(const Key('search-field')), pText);
  await pTester.pumpAndSettle();
}

void main() {
  testWidgets('avant de taper, l\'écran dit quoi chercher', (pTester) async {
    await open(pTester);

    expect(find.text('Chercher dans les éléments, dossiers, papiers et à-faire'), findsWidgets);
    expect(find.byType(ListTile), findsNothing);
  });

  testWidgets('trouve un élément, un dossier, un papier et un à-faire', (pTester) async {
    await open(pTester);

    await type(pTester, 'test');

    expect(find.byKey(const Key('hit-item-u')), findsOneWidget);
    expect(find.byKey(const Key('hit-item-a')), findsOneWidget);
    expect(find.byKey(const Key('hit-folder-f')), findsOneWidget);
    expect(find.byKey(const Key('hit-todo-t')), findsOneWidget);

    await type(pTester, 'paie');

    expect(find.byKey(const Key('hit-paper-p')), findsOneWidget);
    expect(find.text('Fiche de paie 2026-09'), findsOneWidget);
  });

  testWidgets('rien de trouvé le dit', (pTester) async {
    await open(pTester);

    await type(pTester, 'zzzz');

    expect(find.text('Rien de trouvé.'), findsOneWidget);
  });

  testWidgets('un dossier trouvé s\'ouvre', (pTester) async {
    await open(pTester);
    await type(pTester, 'Dossier');

    await pTester.tap(find.byKey(const Key('hit-folder-f')));
    await pTester.pumpAndSettle();

    expect(find.text('Facture test'), findsOneWidget);
  });

  testWidgets('sans papiers, seuls les éléments sont cherchés', (pTester) async {
    await open(pTester, pWithPapers: false);

    await type(pTester, 'test');

    expect(find.byKey(const Key('hit-item-u')), findsOneWidget);
    expect(find.byKey(const Key('hit-folder-f')), findsNothing);
  });

  testWidgets('un type choisi écarte les autres résultats', (pTester) async {
    await open(pTester);
    await type(pTester, 'test');

    await pTester.tap(find.byKey(const Key('kind-folder')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('hit-folder-f')), findsOneWidget);
    expect(find.byKey(const Key('hit-item-u')), findsNothing);
    expect(find.byKey(const Key('hit-todo-t')), findsNothing);

    await pTester.tap(find.byKey(const Key('kind-folder')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('hit-item-u')), findsOneWidget);
  });

  testWidgets('trouve un papier par le texte de sa photo et montre le passage', (pTester) async {
    final vProofs = MemoryProofStore()
      ..names.add('paie.jpg')
      ..text = 'Bulletin de septembre\nPrime exceptionnelle 250,00';
    await open(pTester, pProofs: vProofs);

    await type(pTester, 'prime');

    expect(vProofs.searched, ['paie.jpg']);
    expect(find.byKey(const Key('hit-paper-p')), findsOneWidget);
    expect(find.textContaining('Prime exceptionnelle 250,00'), findsOneWidget);
  });
}
