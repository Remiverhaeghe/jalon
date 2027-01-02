import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/paper_contact.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/people.dart';

void main() {
  test("l'adresse sous le nom du destinataire est lue, pas celle de la banque", () {
    const vText =
        'BANQUE DEMO\n10 avenue du Siège\n75001 PARIS\n\nMonsieur MARC FICTIF\n'
        '12 rue des Lilas\n69000 LYON\n\nRelevé du 01/11/2026';
    final vContact = readPaperContact(vText);
    expect(vContact.address, '12 rue des Lilas, 69000 Lyon');
  });

  test('sans nom de destinataire, aucune adresse', () {
    expect(readPaperContact('12 rue des Lilas\n69000 LYON').address, '');
  });

  test('naissance lue dans une phrase et dans les étiquettes', () {
    final vSentence = readPaperContact('Marc Fictif, né le 03/04/1980 à Saint-Étienne.');
    expect(vSentence.birthDate, DateTime(1980, 4, 3));
    expect(vSentence.birthPlace, 'Saint-Étienne');
    final vCard = readPaperContact(
      'Date de naissance / Date of birth\n05 06 1975\nLieu de naissance / Place of birth\nLYON',
    );
    expect(vCard.birthDate, DateTime(1975, 6, 5));
    expect(vCard.birthPlace, 'Lyon');
    expect(readPaperContact('rien ici').isEmpty, isTrue);
    expect(readPaperContact('né le 31/02/1980').birthDate, isNull);
  });

  test("téléphone et e-mail ne sont lus que s'ils sont ceux de la personne", () {
    final vOwn = readPaperContact(
      'Votre téléphone : 06 12 34 56 78\nVotre adresse e-mail : marc.fictif@demo.test',
    );
    expect(vOwn.mobile, '06 12 34 56 78');
    expect(vOwn.phone, '');
    expect(vOwn.email, 'marc.fictif@demo.test');
    final vLandline = readPaperContact('Votre numéro de téléphone +33 4 78 00 00 00');
    expect(vLandline.phone, '04 78 00 00 00');
    final vBank = readPaperContact('Service client : 01 23 45 67 89\ncontact@banque-demo.test');
    expect(vBank.isEmpty, isTrue);
  });

  test("compléter une fiche n'écrase rien de saisi", () {
    const vPerson = Person(
      id: 'a',
      role: PersonRole.spouse,
      lastName: 'Fictif',
      firstName: 'Marc',
      address: 'Saisie à la main',
    );
    final vDone = completePerson(
      vPerson,
      PaperContact(address: 'Autre', birthDate: DateTime(1980), birthPlace: 'Lyon'),
    );
    expect(vDone.address, 'Saisie à la main');
    expect(vDone.birthDate, DateTime(1980));
    expect(vDone.birthPlace, 'Lyon');
    expect(vDone.role, PersonRole.spouse);
    final vMore = completePerson(
      vPerson,
      const PaperContact(mobile: '06 00 00 00 00', email: 'a@demo.test'),
    );
    expect(vMore.mobile, '06 00 00 00 00');
    expect(vMore.email, 'a@demo.test');
  });

  test('une fiche se retrouve par son nom dans un sens ou dans l\'autre, ou se crée', () {
    const vPeople = [
      Person(id: 'a', role: PersonRole.other, lastName: 'Fictif', firstName: 'Marc'),
    ];
    expect(personNamed(vPeople, 'Fictif Marc')?.id, 'a');
    expect(personNamed(vPeople, 'Autre Nom'), isNull);
    final vNew = newPerson('n', 'Anne Demo-Test', const PaperContact(address: 'x'));
    expect(vNew.firstName, 'Anne');
    expect(vNew.lastName, 'Demo-Test');
    expect(vNew.address, 'x');
  });

  test('le dossier de papiers d\'une fiche se retrouve par son nom', () {
    const vFolders = [
      PaperFolder(id: 'x', name: 'Autre Personne'),
      PaperFolder(id: 'm', name: 'Fictif Marc'),
    ];
    const vPerson = Person(id: 'a', role: PersonRole.other, lastName: 'Fictif', firstName: 'Marc');
    expect(folderOfPerson(vFolders, vPerson)?.id, 'm');
    expect(folderOfPerson(vFolders, const Person(id: 'b', role: PersonRole.other)), isNull);
    expect(folderOfPerson(const [], vPerson), isNull);
  });

  test('une fiche créée pour un contact porte son lien', () {
    final vBank = newPerson('b', 'Léa Fictive', const PaperContact(), pRole: PersonRole.banker);

    expect(vBank.role, PersonRole.banker);
    expect(vBank.firstName, 'Léa');
    expect(newPerson('c', 'Léa Fictive', const PaperContact()).role, PersonRole.other);
  });

  test('le téléphone et l\'e-mail d\'un contact se lisent à côté de son nom', () {
    const vText =
        'Banque Exemple\nVotre conseillère\nMadame Léa FICTIVE\nTél : 01 02 03 04 05\n'
        'lea.fictive@banque-exemple.test\nAgence : 0 800 00 00 00';

    final vContact = readNearbyContact(vText, 'Léa Fictive');

    expect(vContact.phone, '01 02 03 04 05');
    expect(vContact.email, 'lea.fictive@banque-exemple.test');
    expect(vContact.address, isEmpty);
  });

  test('un mobile se range dans le portable, et un nom absent ne donne rien', () {
    expect(
      readNearbyContact('Paul EXEMPLE\n06 11 22 33 44', 'Paul Exemple').mobile,
      '06 11 22 33 44',
    );
    expect(readNearbyContact('Autre\n01 02 03 04 05', 'Paul Exemple').isEmpty, isTrue);
    expect(readNearbyContact('Paul EXEMPLE', '').isEmpty, isTrue);
  });
}
