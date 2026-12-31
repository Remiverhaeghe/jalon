import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/profiles.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/papers_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

Future<(PapersController, ItemsController, SettingsController)> open(
  WidgetTester pTester,
  Profile pProfile,
) async {
  final vPapers = PapersController(MemoryPaperStore(), clock: () => fixedNow);
  await vPapers.load();
  final vItems = ItemsController(MemoryItemStore(), clock: () => fixedNow);
  await vItems.load();
  final vSettings = SettingsController(MemorySettingsStore());
  await vSettings.load();
  await vSettings.setProfile(pProfile);
  await vSettings.setProfileView(ProfileView.only(pProfile.id));
  pTester.view.physicalSize = const Size(800, 3200);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await pTester.pumpWidget(
    localized(PapersScreen(papers: vPapers, items: vItems, settings: vSettings)),
  );
  vItems.view = ProfileView.only(pProfile.id);
  await pTester.pump();

  return (vPapers, vItems, vSettings);
}

void main() {
  // fixedNow : 6 décembre 2026
  final vBaby = Profile(id: 'lea', name: 'Léa', birthDate: DateTime(2026, 11, 20));

  testWidgets('sans date de naissance, pas de calendrier vaccinal', (pTester) async {
    await open(pTester, const Profile(id: 'paul', name: 'Paul'));

    expect(find.byKey(const Key('vaccine-schedule')), findsNothing);
  });

  testWidgets('le calendrier d\'un nouveau-né crée son dossier et ses rendez-vous, sans doublon', (
    pTester,
  ) async {
    final (vPapers, _, _) = await open(pTester, vBaby);
    expect(find.text('Calendrier vaccinal de Léa'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('vaccine-schedule')));
    await pTester.pumpAndSettle();

    final vFolder = vPapers.folders.single;
    expect(vFolder.ownerId, 'lea');
    expect(vFolder.name, 'Léa');
    final vTodos = vPapers.data.todos;
    expect(vTodos, hasLength(10));
    expect(vTodos.first.title, startsWith('Vaccins à 2 mois : '));
    expect(vTodos.first.due, DateTime(2027, 1, 20));
    expect(find.text('10 rendez-vous de vaccination ajoutés pour Léa.'), findsOneWidget);

    await pTester.pump(const Duration(seconds: 6));
    await pTester.tap(find.byKey(const Key('vaccine-schedule')));
    await pTester.pump();
    await pTester.pump(const Duration(milliseconds: 500));

    expect(vPapers.data.todos, hasLength(10));
    expect(find.textContaining('déjà à jour'), findsOneWidget);
  });

  testWidgets('un enfant sans étape à venir n\'a pas de démarche ni de second dossier', (
    pTester,
  ) async {
    final (vPapers, _, _) = await open(
      pTester,
      Profile(id: 'ado', name: 'Max', birthDate: DateTime(2005, 1, 1)),
    );

    await pTester.tap(find.byKey(const Key('vaccine-schedule')));
    await pTester.pumpAndSettle();

    expect(vPapers.data.todos, isEmpty);
    expect(vPapers.folders.map((vFolder) => vFolder.ownerId), everyElement('ado'));
  });

  testWidgets('les visites et bilans d\'un nouveau-né vont dans son dossier, sans doublon', (
    pTester,
  ) async {
    final (vPapers, _, _) = await open(pTester, vBaby);

    await pTester.tap(find.byKey(const Key('checkup-schedule')));
    await pTester.pumpAndSettle();

    final vTodos = vPapers.data.todos;
    expect(vTodos, hasLength(21));
    expect(vTodos.first.title, 'Visite médicale obligatoire à 8 jours');
    expect(vTodos.first.due, DateTime(2026, 11, 28));
    expect(vTodos.any((vTodo) => vTodo.title == 'Bilan bucco-dentaire à 3 ans'), isTrue);
    expect(find.text('21 visites et bilans ajoutés pour Léa.'), findsOneWidget);

    await pTester.pump(const Duration(seconds: 6));
    await pTester.tap(find.byKey(const Key('checkup-schedule')));
    await pTester.pump();
    await pTester.pump(const Duration(milliseconds: 500));

    expect(vPapers.data.todos, hasLength(21));
    expect(find.textContaining('déjà dans ses démarches'), findsOneWidget);
  });

  testWidgets('les démarches d\'un nouveau-né vont dans son dossier, sans doublon', (
    pTester,
  ) async {
    final (vPapers, _, _) = await open(pTester, vBaby);
    expect(find.byKey(const Key('child-tasks')), findsOneWidget);

    await pTester.tap(find.byKey(const Key('child-tasks')));
    await pTester.pump();
    await pTester.pump(const Duration(milliseconds: 500));

    expect(vPapers.data.todos, hasLength(6));
    expect(
      vPapers.data.todos.map((v) => v.title),
      contains('Déclarer la naissance à la mairie (5 jours)'),
    );
    expect(find.text('6 démarches ajoutées pour Léa.'), findsOneWidget);

    await pTester.pump(const Duration(seconds: 6));
    await pTester.tap(find.byKey(const Key('child-tasks')));
    await pTester.pump();
    await pTester.pump(const Duration(milliseconds: 500));

    expect(vPapers.data.todos, hasLength(6));
    expect(find.textContaining('déjà dans ses papiers'), findsOneWidget);
  });

  testWidgets('une ordonnance programme un rappel une semaine avant la fin', (pTester) async {
    final (vPapers, _, _) = await open(pTester, vBaby);
    await pTester.ensureVisible(find.byKey(const Key('child-prescription')));
    await pTester.tap(find.byKey(const Key('child-prescription')));
    await pTester.pumpAndSettle();

    expect(
      pTester.widget<FilledButton>(find.byKey(const Key('prescription-ok'))).onPressed,
      isNull,
    );

    await pTester.enterText(find.byKey(const Key('prescription-label')), 'Sirop');
    await pTester.tap(find.byKey(const Key('prescription-months-1')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('prescription-ok')));
    await pTester.pump();
    await pTester.pump(const Duration(milliseconds: 500));

    final vTodo = vPapers.data.todos.single;
    expect(vTodo.title, startsWith('Renouveler l\'ordonnance : Sirop (fin '));
    expect(vTodo.due, isNotNull);
    expect(find.text('1 rappel de renouvellement ajouté pour Léa.'), findsOneWidget);
  });
}
