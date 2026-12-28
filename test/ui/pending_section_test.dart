import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/profiles.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/ui/pending_section.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  testWidgets('une démarche sans réponse depuis 15 jours propose la relance', (pTester) async {
    final vPapers = PapersController(
      MemoryPaperStore(
        PaperData(
          folders: const [PaperFolder(id: 'f', name: 'Dossier test')],
          todos: [
            PaperTodo(
              id: 'old',
              folderId: 'f',
              kind: TodoKind.ask,
              title: 'Demande ancienne',
              stage: TodoStage.waiting,
              sentOn: fixedNow.subtract(const Duration(days: 20)),
            ),
            PaperTodo(
              id: 'new',
              folderId: 'f',
              kind: TodoKind.ask,
              title: 'Demande récente',
              stage: TodoStage.sent,
              sentOn: fixedNow.subtract(const Duration(days: 3)),
            ),
          ],
        ),
      ),
      clock: () => fixedNow,
    );
    await vPapers.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(Scaffold(body: PendingSection(papers: vPapers))));

    expect(find.byKey(const Key('pending-old')), findsOneWidget);
    expect(find.byKey(const Key('pending-followup-old')), findsOneWidget);
    expect(find.byKey(const Key('pending-followup-new')), findsNothing);
    expect(find.textContaining('depuis 20 jours'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('pending-followup-old')));
    await pTester.pumpAndSettle();

    final vBody = pTester.widget<SelectableText>(find.byKey(const Key('letter-body'))).data!;
    expect(vBody, contains('de ma demande du 16 novembre 2026 : Demande ancienne'));
  });

  testWidgets('le délai de relance choisi décide de la ligne qui propose la relance', (
    pTester,
  ) async {
    final vPapers = PapersController(
      MemoryPaperStore(
        PaperData(
          folders: const [PaperFolder(id: 'f', name: 'Dossier test')],
          todos: [
            PaperTodo(
              id: 'mid',
              folderId: 'f',
              kind: TodoKind.ask,
              title: 'Demande moyenne',
              stage: TodoStage.sent,
              sentOn: fixedNow.subtract(const Duration(days: 10)),
            ),
          ],
        ),
      ),
      clock: () => fixedNow,
    );
    await vPapers.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);

    await pTester.pumpWidget(localized(Scaffold(body: PendingSection(papers: vPapers))));
    expect(find.byKey(const Key('pending-followup-mid')), findsNothing);

    await pTester.pumpWidget(
      localized(Scaffold(body: PendingSection(papers: vPapers, followUpDays: 7))),
    );
    expect(find.byKey(const Key('pending-followup-mid')), findsOneWidget);
  });

  testWidgets('sans démarche partie, la section disparaît', (pTester) async {
    final vPapers = PapersController(MemoryPaperStore(), clock: () => fixedNow);
    await vPapers.load();
    await pTester.pumpWidget(localized(Scaffold(body: PendingSection(papers: vPapers))));

    expect(find.byKey(const Key('pending-section')), findsNothing);
  });

  testWidgets('avec un profil choisi, seules les démarches de ses dossiers apparaissent', (
    pTester,
  ) async {
    PaperTodo todo(String pId, String pFolder) => PaperTodo(
      id: pId,
      folderId: pFolder,
      kind: TodoKind.ask,
      title: 'Demande $pId',
      stage: TodoStage.waiting,
      sentOn: fixedNow.subtract(const Duration(days: 20)),
    );
    final vPapers = PapersController(
      MemoryPaperStore(
        PaperData(
          folders: const [
            PaperFolder(id: 'a', name: 'Dossier A', ownerId: 'marc'),
            PaperFolder(id: 'b', name: 'Dossier B', ownerId: 'lea'),
          ],
          todos: [todo('ta', 'a'), todo('tb', 'b')],
        ),
      ),
      clock: () => fixedNow,
    );
    await vPapers.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: PendingSection(papers: vPapers, view: const ProfileView.only('lea')),
        ),
      ),
    );

    expect(find.byKey(const Key('pending-tb')), findsOneWidget);
    expect(find.byKey(const Key('pending-ta')), findsNothing);
  });
}
