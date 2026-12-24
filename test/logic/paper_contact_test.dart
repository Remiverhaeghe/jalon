import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/paper_contact.dart';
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
}
