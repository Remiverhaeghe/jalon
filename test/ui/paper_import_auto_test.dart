import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/papers_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

void main() {
  testWidgets('ranger sans rien toucher crée le dossier lu et remplit la fiche contact', (
    pTester,
  ) async {
    final vProofs = MemoryProofStore(next: 'doc.pdf')
      ..text =
          'Bulletin de salaire, période du 01/11/2026\nMonsieur MARC FICTIF\n12 rue des Lilas\n69000 LYON';
    final vPapers = PapersController(
      MemoryPaperStore(
        const PaperData(
          folders: [PaperFolder(id: 'p', name: 'Autre personne')],
        ),
      ),
      proofs: vProofs,
      clock: () => fixedNow,
    );
    await vPapers.load();
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await initializeDateFormatting('fr');
    await pTester.pumpWidget(localized(PapersScreen(papers: vPapers, settings: vSettings)));

    await pTester.tap(find.byKey(const Key('import-paper')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('import-pdf')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('import-save')));
    await pTester.pumpAndSettle();

    final vCreated = vPapers.folders.firstWhere((pFolder) => pFolder.name == 'Marc Fictif');
    expect(vPapers.data.papers.single.folderId, vCreated.id);
    final vPerson = vSettings.people.single;
    expect(vPerson.lastName, 'Fictif');
    expect(vPerson.address, '12 rue des Lilas, 69000 Lyon');
  });

  testWidgets('sans personne lue ni dossier choisi, on ne peut pas ranger', (pTester) async {
    final vProofs = MemoryProofStore(next: 'doc.pdf')..text = 'Facture sans nom';
    final vPapers = PapersController(
      MemoryPaperStore(
        const PaperData(
          folders: [PaperFolder(id: 'p', name: 'Autre personne')],
        ),
      ),
      proofs: vProofs,
      clock: () => fixedNow,
    );
    await vPapers.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await initializeDateFormatting('fr');
    await pTester.pumpWidget(localized(PapersScreen(papers: vPapers)));

    await pTester.tap(find.byKey(const Key('import-paper')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('import-pdf')));
    await pTester.pumpAndSettle();

    expect(pTester.widget<FilledButton>(find.byKey(const Key('import-save'))).onPressed, isNull);
  });
}
