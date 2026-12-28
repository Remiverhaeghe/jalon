import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/ui/folder_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

void main() {
  testWidgets('sur un écran étroit, le nom du relevé garde la largeur de la ligne', (
    pTester,
  ) async {
    final vProofs = MemoryProofStore();
    final vPapers = PapersController(
      MemoryPaperStore(
        PaperData(
          folders: const [PaperFolder(id: 'f', name: 'Dossier test')],
          papers: [
            Paper(
              id: 'a',
              folderId: 'f',
              kind: PaperKind.bankStatement,
              period: DateTime(2026, 11),
              proof: 'a.pdf',
            ),
          ],
        ),
      ),
      proofs: vProofs,
      clock: () => fixedNow,
    );
    await vPapers.load();
    pTester.view.physicalSize = const Size(360, 1200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await initializeDateFormatting('fr');
    await pTester.pumpWidget(localized(FolderScreen(papers: vPapers, folderId: 'f')));
    await pTester.pumpAndSettle();

    final vTitle = find.descendant(
      of: find.byKey(const Key('paper-a')),
      matching: find.textContaining('novembre 2026'),
    );
    expect(vTitle, findsOneWidget);
    expect(pTester.getSize(vTitle).width, greaterThan(150));
    expect(pTester.getSize(vTitle).height, lessThan(60));
    expect(find.byKey(const Key('paper-bank-a')), findsOneWidget);
    expect(find.byKey(const Key('paper-delete-a')), findsOneWidget);
  });
}
