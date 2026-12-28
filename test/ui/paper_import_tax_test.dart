import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/state/tax_history_store.dart';
import 'package:jalon/state/tax_notice_settings.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/papers_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

// Texte fictif, dans la mise en page d'un avis d'impôt.
const _notice = '''
Direction générale des finances publiques
Avis d'impôt sur le revenu
Monsieur MARC FICTIF
Impôt et prélèvements sociaux sur les revenus de 2025
Revenu imposable............................................... 32400
Total de l'impôt sur le revenu net........................... 2150
Revenu fiscal de référence 12.............................. 34800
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
  testWidgets('un avis d\'impôt importé remplit le suivi des avis sans rien saisir', (
    pTester,
  ) async {
    final (vPapers, vSettings) = await _open(pTester, _notice);

    expect(find.byKey(const Key('import-tax-line')), findsOneWidget);
    expect(find.textContaining('revenus 2025'), findsOneWidget);
    await pTester.tap(find.byKey(const Key('import-save')));
    await pTester.pumpAndSettle();

    expect(vPapers.data.papers.single.kind, PaperKind.taxNotice);
    final vNotice = vSettings.taxNotices.single;
    expect(vNotice.year, 2025);
    expect(vNotice.incomeCents, 3240000);
    expect(vNotice.taxCents, 215000);
    expect(vSettings.taxIncomeCents, 3480000);
    expect(find.textContaining('Avis d\'impôt repris dans le suivi.'), findsOneWidget);
  });

  testWidgets('un papier qui n\'est pas un avis ne touche pas au suivi', (pTester) async {
    final (_, vSettings) = await _open(
      pTester,
      'Bulletin de salaire, période du 01/11/2026, Marc Fictif',
    );

    expect(find.byKey(const Key('import-tax-line')), findsNothing);
    await pTester.tap(find.byKey(const Key('import-save')));
    await pTester.pumpAndSettle();

    expect(vSettings.taxNotices, isEmpty);
    expect(vSettings.taxIncomeCents, 0);
  });
}
