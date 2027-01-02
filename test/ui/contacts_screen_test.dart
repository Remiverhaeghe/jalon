import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/people.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/contacts_screen.dart';

import '../support/localized.dart';

void main() {
  Future<SettingsController> open(WidgetTester pTester, List<String> pCalls) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setPerson(
      const Person(
        id: 's',
        role: PersonRole.sibling,
        lastName: 'Exemple',
        firstName: 'Camille',
      ),
    );
    await vSettings.setPerson(
      const Person(
        id: 'b',
        role: PersonRole.banker,
        lastName: 'Fictive',
        firstName: 'Léa',
        phone: '01 02 03 04 05',
      ),
    );
    await vSettings.setPerson(
      const Person(id: 't', role: PersonRole.tenant, lastName: 'Demo', firstName: 'Paul'),
    );
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(
      localized(
        ContactsScreen(
          settings: vSettings,
          newId: () => 'n1',
          dialer: (pPhone) async {
            pCalls.add(pPhone);

            return true;
          },
        ),
      ),
    );

    return vSettings;
  }

  testWidgets('seuls les contacts s\'affichent, pas la famille', (pTester) async {
    await open(pTester, []);

    expect(find.byKey(const Key('contact-b')), findsOneWidget);
    expect(find.byKey(const Key('contact-t')), findsOneWidget);
    expect(find.byKey(const Key('contact-s')), findsNothing);
  });

  testWidgets('la recherche filtre par nom ou par lien', (pTester) async {
    await open(pTester, []);

    await pTester.enterText(find.byKey(const Key('contacts-search')), 'locataire');
    await pTester.pump();
    expect(find.byKey(const Key('contact-t')), findsOneWidget);
    expect(find.byKey(const Key('contact-b')), findsNothing);

    await pTester.enterText(find.byKey(const Key('contacts-search')), 'zzz');
    await pTester.pump();
    expect(find.byKey(const Key('contact-t')), findsNothing);
  });

  testWidgets('appeler passe le numéro au téléphone, et supprimer retire la fiche', (pTester) async {
    final vCalls = <String>[];
    final vSettings = await open(pTester, vCalls);

    expect(find.byKey(const Key('contact-call-t')), findsNothing);
    await pTester.tap(find.byKey(const Key('contact-call-b')));
    await pTester.pump();
    expect(vCalls, ['01 02 03 04 05']);

    await pTester.tap(find.byKey(const Key('contact-delete-b')));
    await pTester.pump();
    expect(vSettings.people.map((pPerson) => pPerson.id), isNot(contains('b')));
  });

  testWidgets('un contact s\'ajoute avec son lien choisi dans la fiche', (pTester) async {
    final vSettings = await open(pTester, []);

    await pTester.tap(find.byKey(const Key('contact-add')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('person-last')), 'Notaire');
    await pTester.tap(find.byKey(const Key('person-save')));
    await pTester.pumpAndSettle();

    expect(vSettings.people.any((pPerson) => pPerson.id == 'n1'), isTrue);
  });
}
