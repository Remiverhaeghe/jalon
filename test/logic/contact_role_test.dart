import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/contact_role.dart';
import 'package:jalon/logic/paper_reader.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/people.dart';

List<String> _lines(String pText) => pText.split('\n').map(plainText).toList();

void main() {
  test('la conseillère de la banque est une banque', () {
    final vLines = _lines('Votre conseillère\nMadame Léa FICTIVE\n1 rue Demo');

    expect(contactKindOf(vLines, 'Léa Fictive'), ContactKind.banker);
  });

  test('un locataire, un bailleur et un notaire ont chacun leur lien', () {
    expect(
      contactKindOf(_lines('Locataire : Monsieur Paul EXEMPLE'), 'Paul Exemple'),
      ContactKind.tenant,
    );
    expect(
      contactKindOf(_lines('Le bailleur\nMadame Anne FICTIVE'), 'Anne Fictive'),
      ContactKind.landlord,
    );
    expect(
      contactKindOf(_lines('Maître Jean EXEMPLE, notaire'), 'Jean Exemple'),
      ContactKind.professional,
    );
  });

  test('un nom sans mot de rôle autour n\'est pas un contact', () {
    final vLines = _lines('Bulletin de salaire\nMonsieur Paul FICTIF\n1 rue Demo');

    expect(contactKindOf(vLines, 'Paul Fictif'), isNull);
  });

  test('un mot de rôle trop loin du nom ne compte pas', () {
    final vLines = _lines('Votre conseiller\nligne\nligne\nligne\nMonsieur Paul FICTIF');

    expect(contactKindOf(vLines, 'Paul Fictif'), isNull);
  });

  test('un nom absent du texte ne donne rien, sauf sur une quittance de loyer', () {
    final vLines = _lines('Quittance de loyer');

    expect(contactKindOf(vLines, 'Paul Fictif'), isNull);
    expect(contactKindOf(vLines, 'Paul Fictif', pKind: PaperKind.rentReceipt), ContactKind.tenant);
    expect(contactKindOf(vLines, '', pKind: PaperKind.payslip), isNull);
  });

  test('chaque rôle a sa fiche', () {
    expect(personRoleOf(ContactKind.banker), PersonRole.banker);
    expect(personRoleOf(ContactKind.tenant), PersonRole.tenant);
    expect(personRoleOf(ContactKind.landlord), PersonRole.landlord);
    expect(personRoleOf(ContactKind.professional), PersonRole.professional);
    expect(isContactRole(PersonRole.banker), isTrue);
    expect(isContactRole(PersonRole.spouse), isFalse);
  });
}
