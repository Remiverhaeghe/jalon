import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/ui/paper_hub.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

Paper _paper(String pId, int pMonth, {String pFolder = 'f'}) =>
    Paper(id: pId, folderId: pFolder, kind: PaperKind.payslip, period: DateTime(2026, pMonth));

Future<PapersController> _controller() async {
  final vPapers = PapersController(
    MemoryPaperStore(
      PaperData(
        folders: const [
          PaperFolder(id: 'f', name: 'Dossier test'),
          PaperFolder(id: 'g', name: 'Autre dossier'),
        ],
        papers: [_paper('a', 1), _paper('b', 2), _paper('c', 3)],
      ),
    ),
    clock: () => fixedNow,
  );
  await vPapers.load();

  return vPapers;
}

Widget _hub(PapersController pPapers) => localized(
  Scaffold(
    body: SingleChildScrollView(
      child: PaperHub(
        papers: pPapers.papersFor('f'),
        missing: const {},
        controller: pPapers,
        folderId: 'f',
        tile: (pPaper) => Text('ligne-${pPaper.id}', key: Key('t-${pPaper.id}')),
      ),
    ),
  ),
);

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  testWidgets('cocher deux papiers et les archiver d\'un coup', (pTester) async {
    final vPapers = await _controller();
    await pTester.pumpWidget(_hub(vPapers));

    await pTester.tap(find.byKey(const Key('pick-toggle')));
    await pTester.pump();
    await pTester.tap(find.byKey(const Key('pick-a')));
    await pTester.tap(find.byKey(const Key('pick-b')));
    await pTester.pump();

    expect(find.text('2 choisis'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('pick-archive')));
    await pTester.pumpAndSettle();

    expect(vPapers.papersFor('f').map((pOne) => pOne.id), ['c']);
    expect(vPapers.archivedFor('f').map((pOne) => pOne.id), unorderedEquals(['a', 'b']));
  });

  testWidgets('tout cocher puis ranger dans un autre dossier', (pTester) async {
    final vPapers = await _controller();
    await pTester.pumpWidget(_hub(vPapers));

    await pTester.tap(find.byKey(const Key('pick-toggle')));
    await pTester.pump();
    await pTester.tap(find.byKey(const Key('pick-all')));
    await pTester.pump();
    await pTester.tap(find.byKey(const Key('pick-move')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('move-to-g')));
    await pTester.pumpAndSettle();

    expect(vPapers.papersFor('f'), isEmpty);
    expect(vPapers.papersFor('g'), hasLength(3));
  });

  testWidgets('supprimer demande confirmation puis retire les papiers cochés', (pTester) async {
    final vPapers = await _controller();
    await pTester.pumpWidget(_hub(vPapers));

    await pTester.tap(find.byKey(const Key('pick-toggle')));
    await pTester.pump();
    await pTester.tap(find.byKey(const Key('pick-c')));
    await pTester.pump();
    await pTester.tap(find.byKey(const Key('pick-delete')));
    await pTester.pumpAndSettle();

    expect(find.text('Supprimer 1 papier et son fichier ?'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('pick-delete-ok')));
    await pTester.pumpAndSettle();

    expect(vPapers.papersFor('f').map((pOne) => pOne.id), ['a', 'b']);
  });

  testWidgets('sans contrôleur, pas de sélection', (pTester) async {
    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: PaperHub(
            papers: [_paper('a', 1)],
            missing: const {},
            tile: (pPaper) => Text('ligne-${pPaper.id}'),
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('pick-toggle')), findsNothing);
  });
}
