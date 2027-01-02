import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/people.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/storage/text_clipboard.dart';
import 'package:jalon/ui/people_screen.dart';
import 'package:jalon/ui/person_sheet_screen.dart';

import '../support/localized.dart';

void main() {
  const vPerson = Person(
    id: 'p1',
    role: PersonRole.sibling,
    lastName: 'Fictif',
    firstName: 'Marc',
    mobile: '06 00 00 00 00',
    email: 'marc@exemple.test',
  );

  testWidgets('la fiche montre les coordonnées, les papiers et les démarches', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setPerson(vPerson);
    final vPapers = PapersController(
      MemoryPaperStore(
        PaperData(
          folders: const [PaperFolder(id: 'f', name: 'Marc Fictif')],
          todos: [
            PaperTodo(
              id: 't1',
              folderId: 'f',
              kind: TodoKind.ask,
              title: 'Renouveler la carte',
              due: DateTime(2027, 3, 1),
            ),
          ],
        ),
      ),
    );
    await vPapers.load();
    final vClipboard = MemoryClipboard();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(
      localized(
        PersonSheetScreen(
          person: vPerson,
          settings: vSettings,
          papers: vPapers,
          clipboard: vClipboard,
        ),
      ),
    );

    expect(find.text('Marc FICTIF'), findsWidgets);
    expect(find.text('Aucun papier'), findsOneWidget);
    expect(find.text('1 démarche à faire'), findsOneWidget);
    expect(find.text('Renouveler la carte'), findsOneWidget);
    expect(find.byKey(const Key('person-sheet-address')), findsNothing);

    await pTester.tap(find.byKey(const Key('person-sheet-mobile')));
    await pTester.pump();

    expect(vClipboard.text, '06 00 00 00 00');
  });

  testWidgets('sans coordonnées ni dossier, la fiche le dit et ne plante pas', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    const vEmpty = Person(id: 'e', role: PersonRole.other, lastName: 'Vide');
    await pTester.pumpWidget(localized(PersonSheetScreen(person: vEmpty, settings: vSettings)));

    expect(find.byKey(const Key('person-sheet-no-contact')), findsOneWidget);
    expect(find.text('Aucune démarche à faire'), findsOneWidget);
  });

  testWidgets('la liste des fiches ouvre la fiche d\'une personne', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setPerson(vPerson);
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(PeopleScreen(settings: vSettings)));

    await pTester.tap(find.byKey(const Key('person-sheet-open-p1')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('person-sheet-head')), findsOneWidget);
  });
}
