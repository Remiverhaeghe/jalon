import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/emergency_sheet.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/people.dart';

void main() {
  const vAlone = Person(id: 'a', role: PersonRole.concerned, lastName: 'Martin');
  const vSpouse = Person(id: 'b', role: PersonRole.spouse, mobile: '0600000000');
  const vParent = Person(id: 'c', role: PersonRole.parent, email: 'p@example.org');

  test('fiche vide sans proche joignable ni contrat', () {
    expect(buildEmergencySheet(const [], const [vAlone]).isEmpty, isTrue);
  });

  test('proches joignables rangés par lien', () {
    final vSheet = buildEmergencySheet(const [], const [vSpouse, vAlone, vParent]);

    expect(vSheet.people.map((v) => v.id), ['c', 'b']);
    expect(vSheet.isEmpty, isFalse);
  });

  test('contrats en cours avec référence ou contact, par nom', () {
    const vB = JalonItem(
      id: '1',
      family: DueFamily.subscription,
      name: 'Électricité',
      reference: 'N-1',
    );
    const vA = JalonItem(
      id: '2',
      family: DueFamily.subscription,
      name: 'assurance',
      contact: '0100000000',
    );
    const vNone = JalonItem(id: '3', family: DueFamily.subscription, name: 'Sans');
    const vStopped = JalonItem(
      id: '4',
      family: DueFamily.subscription,
      name: 'Arrêté',
      reference: 'X',
      stopped: true,
    );
    const vUpkeep = JalonItem(id: '5', family: DueFamily.upkeep, name: 'Chaudière', reference: 'Y');

    final vSheet = buildEmergencySheet(const [vB, vA, vNone, vStopped, vUpkeep], const []);

    expect(vSheet.contracts.map((v) => v.id), ['2', '1']);
  });
}
