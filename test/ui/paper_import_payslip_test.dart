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

// Texte fictif, dans la mise en page d'un bulletin de salaire.
const _slip = '''
Bulletin de salaire
Période du 01/11/2026 au 30/11/2026
Marc Fictif
          Salaire de base           151.67    12.3456    1 872.34
''';

Future<(PapersController, SettingsController)> _open(WidgetTester pTester, String pText) async {
  final vProofs = MemoryProofStore(next: 'avis.pdf')..text = pText;
  final vPapers = PapersController(
    MemoryPaperStore(
      const PaperData(
        folders: [PaperFolder(id: 'm', name: 'Marc Fictif')],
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

  return (vPapers, vSettings);
}

void main() {
  testWidgets('un bulletin importé est annoncé puis repris dans le contrôle des bulletins', (
    pTester,
  ) async {
    final (vPapers, vSettings) = await _open(pTester, _slip);

    expect(find.byKey(const Key('import-fill-line')), findsOneWidget);
    expect(find.textContaining('Sera repris : bulletin de'), findsOneWidget);
    await pTester.tap(find.byKey(const Key('import-save')));
    await pTester.pumpAndSettle();

    expect(vPapers.data.papers.single.kind, PaperKind.payslip);
    expect(vSettings.payslips.single.baseCents, 187234);
    expect(find.textContaining('Bulletin repris'), findsOneWidget);
  });

  testWidgets('un papier sans rien à reprendre n\'annonce rien', (pTester) async {
    await _open(pTester, 'Facture sans rapport');

    expect(find.byKey(const Key('import-fill-line')), findsNothing);
  });

  testWidgets('le bouton Annuler retire le bulletin repris', (pTester) async {
    final (_, vSettings) = await _open(pTester, _slip);
    await pTester.tap(find.byKey(const Key('import-save')));
    await pTester.pumpAndSettle();
    expect(vSettings.payslips, hasLength(1));

    await pTester.tap(find.byKey(const Key('import-undo-fill')));
    await pTester.pumpAndSettle();

    expect(vSettings.payslips, isEmpty);
  });
}
