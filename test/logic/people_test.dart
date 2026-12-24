import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/people.dart';

void main() {
  test('une fiche survit au JSON, les champs vides sont omis', () {
    final vPerson = Person(
      id: 'a',
      role: PersonRole.sibling,
      lastName: 'Exemple',
      firstName: 'Camille',
      birthDate: DateTime(1990, 3, 4),
      mobile: '06 00 00 00 00',
    );

    final vJson = vPerson.toJson();
    final vBack = Person.fromJson(vJson)!;

    expect(vJson.containsKey('address'), isFalse);
    expect(vBack.role, PersonRole.sibling);
    expect(vBack.birthDate, DateTime(1990, 3, 4));
    expect(vBack.mobile, '06 00 00 00 00');
    expect(vBack.displayName, 'Camille EXEMPLE');
  });

  test('une ligne sans identifiant est ignorée, un lien inconnu devient autre', () {
    final vPeople = peopleFromJson([
      {'role': 'parent'},
      {'id': 'b', 'role': 'cousin'},
      'n\'importe quoi',
    ]);

    expect(vPeople.single.id, 'b');
    expect(vPeople.single.role, PersonRole.other);
  });

  test('les liens famille et ami se relisent, un lien inconnu devient autre', () {
    for (final vRole in [PersonRole.family, PersonRole.friend]) {
      expect(Person.fromJson(Person(id: 'x', role: vRole).toJson())!.role, vRole);
    }
    expect(Person.fromJson({'id': 'x', 'role': 'inconnu'})!.role, PersonRole.other);
  });

  test('les infos qui manquent à une fiche se comptent', () {
    expect(const Person(id: 'a', role: PersonRole.other).missingCount, 4);
    expect(
      Person(
        id: 'a',
        role: PersonRole.other,
        address: '1 rue Demo',
        birthDate: DateTime(1980),
        mobile: '0600000000',
        email: 'a@demo.test',
      ).missingCount,
      0,
    );
    expect(const Person(id: 'a', role: PersonRole.other, phone: '0100000000').missingCount, 3);
  });

  test('la personne concernée passe devant, les autres gardent leur ordre', () {
    final vSorted = sortedPeople(const [
      Person(id: '1', role: PersonRole.parent),
      Person(id: '2', role: PersonRole.concerned),
      Person(id: '3', role: PersonRole.parent),
    ]);

    expect([for (final vPerson in vSorted) vPerson.id], ['2', '1', '3']);
  });

  test('la date de naissance se lit en jj/mm/aaaa et refuse un faux jour', () {
    expect(parseFrenchDate('04/03/1990'), DateTime(1990, 3, 4));
    expect(parseFrenchDate(' 4-3-1990 '), DateTime(1990, 3, 4));
    expect(parseFrenchDate('31/02/1990'), isNull);
    expect(parseFrenchDate('1990'), isNull);
    expect(formatFrenchDate(DateTime(1990, 3, 4)), '04/03/1990');
  });
}
