import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/people.dart';
import 'package:jalon/logic/profiles.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/storage/text_clipboard.dart';
import 'package:jalon/ui/people_screen.dart';

import '../support/localized.dart';

void main() {
  testWidgets('ajouter une fiche, la copier puis la supprimer', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    final vClipboard = MemoryClipboard();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(
      localized(PeopleScreen(settings: vSettings, clipboard: vClipboard, newId: () => 'p1')),
    );

    expect(find.textContaining('Aucune fiche'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('person-add')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('person-last')), 'Exemple');
    await pTester.enterText(find.byKey(const Key('person-first')), 'Camille');
    await pTester.enterText(find.byKey(const Key('person-birth')), '04/03/1990');
    await pTester.enterText(find.byKey(const Key('person-mobile')), '06 00 00 00 00');
    await pTester.tap(find.byKey(const Key('person-save')));
    await pTester.pumpAndSettle();

    expect(vSettings.people.single.birthDate, DateTime(1990, 3, 4));
    expect(find.text('Camille EXEMPLE'), findsOneWidget);
    // Adresse et e-mail manquent : la pastille dit 2
    expect(
      find.descendant(of: find.byKey(const Key('person-missing-p1')), matching: find.text('2')),
      findsOneWidget,
    );

    await pTester.tap(find.byKey(const Key('person-copy-p1')));
    await pTester.pump();

    expect(vClipboard.text, contains('Nom : EXEMPLE'));
    expect(vClipboard.text, contains('Date de naissance : 04/03/1990'));
    expect(vClipboard.text, contains('Portable : 06 00 00 00 00'));

    await pTester.tap(find.byKey(const Key('person-delete-p1')));
    await pTester.pumpAndSettle();

    expect(vSettings.people, isEmpty);
  });

  testWidgets('une fiche au nom d\'un dossier de papiers propose d\'ouvrir ses papiers', (
    pTester,
  ) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setPerson(
      const Person(id: 'p1', role: PersonRole.other, lastName: 'Fictif', firstName: 'Marc'),
    );
    await vSettings.setPerson(
      const Person(id: 'p2', role: PersonRole.other, lastName: 'Autre', firstName: 'Anne'),
    );
    final vPapers = PapersController(
      MemoryPaperStore(
        const PaperData(
          folders: [PaperFolder(id: 'f', name: 'Marc Fictif')],
        ),
      ),
    );
    await vPapers.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(PeopleScreen(settings: vSettings, papers: vPapers)));

    expect(find.byKey(const Key('person-papers-p1')), findsOneWidget);
    expect(find.byKey(const Key('person-papers-p2')), findsNothing);
  });

  testWidgets('une fiche de la famille entre aux proches d\'un geste, pas un contact', (
    pTester,
  ) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setPerson(
      const Person(id: 's', role: PersonRole.sibling, lastName: 'Exemple', firstName: 'Camille'),
    );
    await vSettings.setPerson(
      const Person(id: 'b', role: PersonRole.banker, lastName: 'Fictive', firstName: 'Léa'),
    );
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(PeopleScreen(settings: vSettings, newId: () => 'n1')));

    expect(find.text('Banque'), findsOneWidget);
    expect(find.byKey(const Key('person-promote-b')), findsNothing);

    await pTester.tap(find.byKey(const Key('person-promote-s')));
    await pTester.pumpAndSettle();

    final vProfile = vSettings.profiles.single;
    expect(vProfile.name, 'Camille Exemple');
    expect(vProfile.relation, ProfileRelation.sibling);
    expect(find.byKey(const Key('person-promote-s')), findsNothing);
  });

  testWidgets('les alertes signalent un contact sans téléphone et un dossier sans fiche', (
    pTester,
  ) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setPerson(
      const Person(id: 'b', role: PersonRole.banker, lastName: 'Fictive', firstName: 'Léa'),
    );
    final vPapers = PapersController(
      MemoryPaperStore(
        const PaperData(
          folders: [PaperFolder(id: 'f', name: 'Marc Fictif', ownerId: 'p2')],
        ),
      ),
    );
    await vPapers.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(
      localized(PeopleScreen(settings: vSettings, papers: vPapers, newId: () => 'n1')),
    );

    expect(find.byKey(const Key('people-alerts')), findsOneWidget);
    expect(find.text('Léa FICTIVE : pas de téléphone'), findsOneWidget);
    expect(find.text('Dossier « Marc Fictif » sans fiche'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('people-alert-folder-f')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('person-save')), findsOneWidget);
  });

  testWidgets('sans manque, aucune alerte n\'est affichée', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await pTester.pumpWidget(localized(PeopleScreen(settings: vSettings)));

    expect(find.byKey(const Key('people-alerts')), findsNothing);
  });
}
