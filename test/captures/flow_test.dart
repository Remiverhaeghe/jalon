@Tags(['captures'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/app.dart';
import 'package:jalon/logic/demo_household.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/state/job_store.dart';
import 'package:jalon/state/loans_store.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/storage/settings_store.dart';

import 'captures_test.dart' show captureScreen, loadCaptureFonts;
import 'flow_crawler.dart';

/// Parcours de l'appli sur le foyer fictif : chaque écran atteint est photographié et son lien avec
/// l'écran d'où l'on vient est noté dans `png/flow.json`, pour dessiner le parcours.
void main() {
  setUpAll(loadCaptureFonts);

  testWidgets(
    'parcours de l\'appli sur le foyer fictif',
    timeout: const Timeout(Duration(minutes: 45)),
    (pTester) async {
      pTester.view.physicalSize = const Size(1080, 2340);
      pTester.view.devicePixelRatio = 3;
      pTester.platformDispatcher.localeTestValue = const Locale('fr');
      pTester.platformDispatcher.localesTestValue = const [Locale('fr')];
      addTearDown(pTester.view.reset);
      addTearDown(pTester.platformDispatcher.clearLocaleTestValue);
      addTearDown(pTester.platformDispatcher.clearLocalesTestValue);

      final vNow = DateTime(2026, 12, 6, 10);
      final vHome = demoHousehold(vNow);
      final vItems = ItemsController(MemoryItemStore(vHome.items), clock: () => vNow);
      await vItems.load();
      final vSettings = SettingsController(
        MemorySettingsStore({'helpSeen': true}),
        clock: () => vNow,
      );
      await vSettings.load();
      for (final vSlip in vHome.payslips) {
        await vSettings.setPayslip(vSlip);
      }
      await vSettings.setJob('', vHome.job);
      await vSettings.setLoan(vHome.loan);
      final vPapers = PapersController(
        MemoryPaperStore(PaperData(folders: vHome.folders, papers: vHome.papers)),
        clock: () => vNow,
      );
      await vPapers.load();
      await pTester.pumpWidget(JalonApp(items: vItems, settings: vSettings, papers: vPapers));

      await crawlScreens(pTester, captureScreen);
    },
  );
}
