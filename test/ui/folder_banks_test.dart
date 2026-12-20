import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/ui/folder_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

Paper _statement(String pId, int pMonth, {String? pBank}) => Paper(
  id: pId,
  folderId: 'f',
  kind: PaperKind.bankStatement,
  period: DateTime(2026, pMonth),
  bank: pBank,
);

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  testWidgets('les relevés se rangent par banque et la banque se choisit à la main', (
    pTester,
  ) async {
    final vPapers = PapersController(
      MemoryPaperStore(
        PaperData(
          folders: const [PaperFolder(id: 'f', name: 'Dossier test')],
          papers: [
            _statement('a', 3, pBank: 'cic'),
            _statement('b', 4, pBank: 'cic'),
            _statement('c', 5, pBank: 'societe-generale'),
            _statement('d', 6),
          ],
        ),
      ),
      clock: () => fixedNow,
    );
    await vPapers.load();
    pTester.view.physicalSize = const Size(800, 4800);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(FolderScreen(papers: vPapers, folderId: 'f')));
    await pTester.pumpAndSettle();

    expect(find.text('CIC · 2 relevés'), findsOneWidget);
    expect(find.text('Société Générale · 1 relevé'), findsOneWidget);
    expect(find.text('Banque non précisée · 1 relevé'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('paper-bank-d')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('bank-choice-cic')));
    await pTester.pumpAndSettle();

    expect(find.text('CIC · 3 relevés'), findsOneWidget);
    expect(find.text('Banque non précisée · 1 relevé'), findsNothing);
  });

  testWidgets('un mois manquant, un doublon et un nom de compte se voient', (pTester) async {
    final vPapers = PapersController(
      MemoryPaperStore(
        PaperData(
          folders: const [PaperFolder(id: 'f', name: 'Dossier test')],
          papers: [
            _statement('a', 9, pBank: 'cic'),
            _statement('b', 9, pBank: 'cic'),
            _statement('c', 11, pBank: 'cic'),
          ],
        ),
      ),
      clock: () => fixedNow,
    );
    await vPapers.load();
    pTester.view.physicalSize = const Size(800, 4800);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(FolderScreen(papers: vPapers, folderId: 'f')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('bank-missing-cic-')), findsOneWidget);
    expect(find.textContaining('Relevés manquants'), findsOneWidget);
    expect(find.byKey(const Key('paper-duplicate-a')), findsOneWidget);
    expect(find.byKey(const Key('paper-duplicate-b')), findsOneWidget);
    expect(find.byKey(const Key('paper-duplicate-c')), findsNothing);

    await pTester.tap(find.byKey(const Key('paper-account-c')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('account-name')), 'Livret');
    await pTester.tap(find.byKey(const Key('account-save')));
    await pTester.pumpAndSettle();

    expect(find.text('CIC · Livret · 1 relevé'), findsOneWidget);
    expect(find.text('CIC · 2 relevés'), findsOneWidget);
  });

  testWidgets('les anciennes versions se rangent à part et se remettent d\'un geste', (
    pTester,
  ) async {
    final vPapers = PapersController(
      MemoryPaperStore(
        PaperData(
          folders: const [PaperFolder(id: 'f', name: 'Dossier test')],
          papers: [_statement('a', 3).withArchived(pArchived: true), _statement('b', 4)],
        ),
      ),
      clock: () => fixedNow,
    );
    await vPapers.load();
    pTester.view.physicalSize = const Size(800, 4800);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(FolderScreen(papers: vPapers, folderId: 'f')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('paper-b')), findsOneWidget);
    expect(find.byKey(const Key('paper-a')), findsNothing);

    await pTester.tap(find.byKey(const Key('papers-archived')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('paper-restore-a')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('paper-a')), findsOneWidget);
    expect(find.byKey(const Key('papers-archived')), findsNothing);
  });

  testWidgets('le dossier de location compte les pièces déjà rangées', (pTester) async {
    final vPapers = PapersController(
      MemoryPaperStore(
        PaperData(
          folders: const [PaperFolder(id: 'f', name: 'Dossier test')],
          papers: [
            Paper(
              id: 'i',
              folderId: 'f',
              kind: PaperKind.identity,
              period: DateTime(2020),
            ),
          ],
        ),
      ),
      clock: () => fixedNow,
    );
    await vPapers.load();
    pTester.view.physicalSize = const Size(800, 4800);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(FolderScreen(papers: vPapers, folderId: 'f')));
    await pTester.pumpAndSettle();

    expect(find.textContaining('1 pièces prêtes sur 5'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('tenant-file')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('tenant-piece-identity')), findsOneWidget);
    expect(find.text('0 / 3'), findsWidgets);
  });
}
