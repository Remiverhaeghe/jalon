import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/people.dart';
import 'package:jalon/logic/people_alerts.dart';

void main() {
  const vBanker = Person(
    id: 'b',
    role: PersonRole.banker,
    lastName: 'Exemple',
    firstName: 'Alice',
  );

  test('un contact sans aucun téléphone est signalé, avec un portable il ne l\'est plus', () {
    final vAlerts = peopleAlerts([vBanker], const []);

    expect(vAlerts.single.kind, PeopleAlertKind.contactNoPhone);
    expect(vAlerts.single.id, 'b');
    expect(
      peopleAlerts([
        const Person(
          id: 'b',
          role: PersonRole.banker,
          lastName: 'Exemple',
          firstName: 'Alice',
          mobile: '0600000000',
        ),
      ], const []),
      isEmpty,
    );
  });

  test('un membre du foyer sans téléphone n\'est pas un contact : pas d\'alerte', () {
    expect(
      peopleAlerts([
        const Person(id: 'p', role: PersonRole.parent, lastName: 'Fictif', firstName: 'Marc'),
      ], const []),
      isEmpty,
    );
  });

  test('un dossier de la famille sans fiche est signalé, celui de « moi » jamais', () {
    const vFolders = [
      PaperFolder(id: 'f1', name: 'Léa Fictive', ownerId: 'p1'),
      PaperFolder(id: 'f2', name: 'Marc Fictif', ownerId: 'p2'),
      PaperFolder(id: 'f3', name: 'Moi Exemple'),
    ];
    final vAlerts = peopleAlerts([
      const Person(id: 'x', role: PersonRole.child, lastName: 'Fictive', firstName: 'Léa'),
    ], vFolders);

    expect(vAlerts.map((pOne) => pOne.id), ['f2']);
    expect(vAlerts.single.kind, PeopleAlertKind.folderNoPerson);
    expect(vAlerts.single.name, 'Marc Fictif');
  });

  test('les dossiers sans fiche passent avant les contacts sans téléphone', () {
    final vAlerts = peopleAlerts(
      [vBanker],
      const [PaperFolder(id: 'f2', name: 'Marc Fictif', ownerId: 'p2')],
    );

    expect(vAlerts.map((pOne) => pOne.kind), [
      PeopleAlertKind.folderNoPerson,
      PeopleAlertKind.contactNoPhone,
    ]);
  });
}
