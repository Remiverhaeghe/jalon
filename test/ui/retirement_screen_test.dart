import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jalon/logic/people.dart';
import 'package:jalon/logic/retirement.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/state/retirement_store.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/retirement_screen.dart';

import '../support/localized.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  testWidgets('la saisie donne le taux de couverture, son feu et le versement', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(RetirementScreen(settings: vSettings)));

    expect(find.byKey(const Key('retirement-light')), findsNothing);

    await pTester.enterText(find.byKey(const Key('retirement-income')), '3000');
    await pTester.enterText(find.byKey(const Key('retirement-pension')), '1500');
    await pTester.enterText(find.byKey(const Key('retirement-years')), '20');
    await pTester.enterText(find.byKey(const Key('retirement-saved')), '20000');
    await pTester.tap(find.byKey(const Key('retirement-save')));
    await pTester.pumpAndSettle();

    expect(vSettings.retirementPlan!.pensionCents, 150000);
    expect(find.byKey(const Key('retirement-light-watch')), findsOneWidget);
    expect(find.text('La pension couvre 50 % du revenu'), findsOneWidget);
    expect(find.byKey(const Key('retirement-saving')), findsOneWidget);
  });

  testWidgets('une saisie incomplète n\'enregistre rien', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(RetirementScreen(settings: vSettings)));

    await pTester.enterText(find.byKey(const Key('retirement-income')), '3000');
    await pTester.tap(find.byKey(const Key('retirement-save')));
    await pTester.pumpAndSettle();

    expect(vSettings.retirementPlan, isNull);
  });

  testWidgets('la naissance donne l\'âge légal, les années restantes et les démarches', (
    pTester,
  ) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await vSettings.setPerson(
      Person(id: 'me', role: PersonRole.concerned, birthDate: DateTime(1990, 5, 20)),
    );
    final vOpened = <Uri>[];
    await pTester.pumpWidget(
      localized(
        RetirementScreen(
          settings: vSettings,
          now: DateTime(2027, 1, 2),
          launcher: (pUri) async {
            vOpened.add(pUri);

            return true;
          },
        ),
      ),
    );

    expect(find.byKey(const Key('retirement-rule')), findsOneWidget);
    expect(find.text('64 ans'), findsOneWidget);
    expect(find.text('172'), findsOneWidget);
    expect(find.textContaining('mai 2054'), findsOneWidget);
    expect(find.textContaining('novembre 2053'), findsOneWidget);
    final vYears = pTester.widget<TextField>(find.byKey(const Key('retirement-years')));
    expect(vYears.controller!.text, '27');

    await pTester.tap(find.byKey(const Key('retirement-step-career')));
    await pTester.pump();
    expect(vSettings.retirementSteps, {'career'});

    await pTester.tap(find.byKey(const Key('retirement-link-career')));
    await pTester.pump();
    expect(vOpened.single.host, 'www.info-retraite.fr');
  });

  testWidgets('sans naissance, l\'écran le dit', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(RetirementScreen(settings: vSettings)));

    expect(find.byKey(const Key('retirement-no-birth')), findsOneWidget);
    expect(find.byKey(const Key('retirement-rule')), findsNothing);
  });

  testWidgets('les trimestres donnent un feu, la comparaison à 67 ans et l\'échéance', (
    pTester,
  ) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    pTester.view.physicalSize = const Size(800, 3600);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await vSettings.setPerson(
      Person(id: 'me', role: PersonRole.concerned, birthDate: DateTime(1990, 5, 20)),
    );
    await vSettings.setRetirementQuarters(100);
    await vSettings.setRetirementPlan(
      const RetirementPlan(incomeCents: 300000, pensionCents: 90000, yearsLeft: 27),
    );
    final vPapers = PapersController(MemoryPaperStore(), clock: () => DateTime(2027, 1, 2));
    await vPapers.load();
    await pTester.pumpWidget(
      localized(RetirementScreen(settings: vSettings, papers: vPapers, now: DateTime(2027, 1, 2))),
    );

    expect(find.byKey(const Key('retirement-quarters-good')), findsOneWidget);
    expect(find.byKey(const Key('retirement-compare')), findsNothing);

    await vSettings.setRetirementQuarters(56);
    await pTester.pump();
    expect(find.byKey(const Key('retirement-quarters-watch')), findsOneWidget);
    expect(find.byKey(const Key('retirement-compare')), findsOneWidget);

    await pTester.tap(find.byKey(const Key('retirement-add-due')));
    await pTester.pumpAndSettle();
    expect(vPapers.data.todos.single.title, 'Demander ma retraite');
    expect(vPapers.data.todos.single.due, DateTime(2053, 11, 20));
  });
}
