import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/setup_guide.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/file_sharer.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/setup_guide_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

void main() {
  testWidgets('le guide liste les étapes, laisse de côté et remet une étape, sans rien bloquer', (
    pTester,
  ) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    final vPapers = PapersController(
      MemoryPaperStore(
        PaperData(
          folders: const [PaperFolder(id: 'f', name: 'Moi')],
          papers: [
            Paper(id: 'p', folderId: 'f', kind: PaperKind.payslip, period: DateTime(2026, 11)),
          ],
        ),
      ),
      clock: () => fixedNow,
    );
    await vPapers.load();
    final vItems = ItemsController(MemoryItemStore(), clock: () => fixedNow);
    await vItems.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(
      localized(SetupGuideScreen(settings: vSettings, papers: vPapers, items: vItems)),
    );

    expect(find.byKey(const Key('guide-state-payslip-done')), findsOneWidget);
    expect(find.byKey(const Key('guide-state-taxNotice-todo')), findsOneWidget);
    expect(find.text('1/${GuideStep.values.length}'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('guide-skip-pension')));
    await pTester.pump();

    expect(find.byKey(const Key('guide-state-pension-skipped')), findsOneWidget);
    expect(find.text('2/${GuideStep.values.length}'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('guide-back-pension')));
    await pTester.pump();

    expect(find.byKey(const Key('guide-state-pension-todo')), findsOneWidget);
    expect(find.text('1/${GuideStep.values.length}'), findsOneWidget);
  });

  testWidgets('un objectif ne garde que ses étapes et la demande liste ce qui manque', (
    pTester,
  ) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    final vPapers = PapersController(
      MemoryPaperStore(
        const PaperData(
          folders: [PaperFolder(id: 'f', name: 'Moi')],
        ),
      ),
      clock: () => fixedNow,
    );
    await vPapers.load();
    final vItems = ItemsController(MemoryItemStore(), clock: () => fixedNow);
    await vItems.load();
    final vSharer = MemoryFileSharer();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(
      localized(
        SetupGuideScreen(settings: vSettings, papers: vPapers, items: vItems, sharer: vSharer),
      ),
    );

    await pTester.tap(find.byKey(const Key('guide-goal-car')));
    await pTester.pump();

    expect(find.byKey(const Key('guide-car')), findsOneWidget);
    expect(find.byKey(const Key('guide-payslip')), findsNothing);
    expect(find.text('0/2'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('guide-ask')));
    await pTester.pump();

    expect(vSharer.shared.single.content, contains('Voiture'));
    expect(vSharer.shared.single.content, contains('Assurance habitation'));
    expect(vSharer.shared.single.content, isNot(contains('Bulletin de paie')));
  });
}
