import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/state/consultation_mode.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/activity_screen.dart';
import 'package:jalon/ui/main_shell.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

Future<void> open(WidgetTester pTester, {bool pWithPapers = true}) async {
  final vItems = ItemsController(MemoryItemStore(), clock: () => fixedNow);
  await vItems.load();
  final vSettings = SettingsController(MemorySettingsStore({'helpSeen': true}));
  await vSettings.load();
  PapersController? vPapers;
  if (pWithPapers) {
    vPapers = PapersController(MemoryPaperStore(), clock: () => fixedNow);
    await vPapers.load();
  }
  pTester.view.physicalSize = const Size(800, 3200);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await pTester.pumpWidget(
    localized(MainShell(items: vItems, settings: vSettings, papers: vPapers)),
  );
}

Future<void> goTo(WidgetTester pTester, String pTab) async {
  await pTester.tap(find.byKey(Key('tab-$pTab')));
  await pTester.pumpAndSettle();
}

void main() {
  testWidgets('cinq onglets, l\'accueil d\'abord et sans menu de pastilles', (pTester) async {
    await open(pTester);

    expect(find.byKey(const Key('main-tabs')), findsOneWidget);
    for (final vTab in ['today', 'money', 'papers', 'house', 'more']) {
      expect(find.byKey(Key('tab-$vTab')), findsOneWidget);
    }
    expect(find.byKey(const Key('home-menu')), findsNothing);
    expect(find.text('Rien à venir'), findsOneWidget);
  });

  testWidgets('sans dossiers de papiers, il n\'y a pas d\'onglet Papiers', (pTester) async {
    await open(pTester, pWithPapers: false);

    expect(find.byKey(const Key('tab-papers')), findsNothing);
    await goTo(pTester, 'more');
    expect(find.byKey(const Key('more-settings')), findsOneWidget);
  });

  testWidgets('chaque onglet ouvre son écran', (pTester) async {
    await open(pTester);

    await goTo(pTester, 'house');
    expect(find.byKey(const Key('house-rental')), findsOneWidget);
    expect(find.byKey(const Key('house-car')), findsOneWidget);
    expect(find.byKey(const Key('house-warranties')), findsOneWidget);
    expect(find.byKey(const Key('house-move')), findsOneWidget);
    await goTo(pTester, 'money');
    expect(find.byKey(const Key('analysis-reviews')), findsOneWidget);
    expect(find.byKey(const Key('analysis-statements')), findsOneWidget);
    expect(find.byKey(const Key('money-job')), findsOneWidget);
    expect(find.byKey(const Key('money-overview')), findsOneWidget);
    expect(find.byKey(const Key('money-holdings')), findsOneWidget);
    await goTo(pTester, 'papers');
    expect(find.textContaining('Aucun dossier'), findsOneWidget);
    await goTo(pTester, 'more');
    expect(find.byKey(const Key('more-settings')), findsOneWidget);
    await goTo(pTester, 'today');
    expect(find.text('Rien à venir'), findsOneWidget);
  });

  testWidgets('Argent ouvre les bilans, et Paramètres les mentions légales et la version', (
    pTester,
  ) async {
    await open(pTester);
    await goTo(pTester, 'money');

    await pTester.tap(find.byKey(const Key('analysis-reviews')));
    await pTester.pumpAndSettle();
    expect(find.text('Bilans'), findsWidgets);
    await pTester.tap(find.byType(BackButton));
    await pTester.pumpAndSettle();

    await goTo(pTester, 'more');
    await pTester.tap(find.byKey(const Key('more-settings')));
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('settings-journal')), findsOneWidget);
    expect(find.byKey(const Key('settings-backup')), findsOneWidget);
    expect(find.byKey(const Key('settings-health')), findsOneWidget);
    expect(find.byKey(const Key('settings-version')), findsOneWidget);

    await pTester.tap(find.byKey(const Key('settings-legal')));
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('legal-body')), findsOneWidget);
    expect(find.textContaining('Rien ne part sur Internet'), findsOneWidget);
  });

  testWidgets('le mode consultation affiche son bandeau et se quitte d\'un geste', (pTester) async {
    addTearDown(() => ConsultationMode.active = false);
    await open(pTester);
    await goTo(pTester, 'more');
    await pTester.tap(find.byKey(const Key('more-settings')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('consultation-banner')), findsNothing);
    await pTester.tap(find.byKey(const Key('settings-consultation')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byType(BackButton));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('consultation-banner')), findsOneWidget);
    await pTester.tap(find.byKey(const Key('consultation-exit')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('consultation-banner')), findsNothing);
  });

  testWidgets('Paramètres ouvre les proches et le journal avec envoi au PC', (pTester) async {
    await open(pTester);
    await goTo(pTester, 'more');
    await pTester.tap(find.byKey(const Key('more-settings')));
    await pTester.pumpAndSettle();

    await pTester.tap(find.byKey(const Key('settings-people')));
    await pTester.pumpAndSettle();
    expect(find.text('Les proches'), findsWidgets);
    await pTester.tap(find.byType(BackButton));
    await pTester.pumpAndSettle();

    await pTester.tap(find.byKey(const Key('settings-journal')));
    await pTester.pumpAndSettle();
    expect(find.byType(ActivityScreen), findsOneWidget);
    await pTester.tap(find.byType(BackButton));
    await pTester.pumpAndSettle();

    await pTester.tap(find.byKey(const Key('settings-backup')));
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('backup-activity')), findsOneWidget);
  });

  testWidgets('Maison ouvre le carnet d\'entretien', (pTester) async {
    await open(pTester);
    await goTo(pTester, 'house');

    await pTester.tap(find.byKey(const Key('house-car')));
    await pTester.pumpAndSettle();

    expect(find.text('Carnet d\'entretien'), findsWidgets);
  });
}
