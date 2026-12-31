import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/owner_match.dart';
import 'package:jalon/logic/profiles.dart';

void main() {
  test('les mots d\'un nom ignorent accents, majuscules et ponctuation', () {
    expect(nameWords('DUPONT Jean-Marc'), {'dupont', 'jean', 'marc'});
    expect(nameWords('  Éloïse  Çelik '), {'eloise', 'celik'});
    expect(nameWords(''), isEmpty);
  });

  test('deux noms identiques dans un autre ordre désignent la même personne', () {
    expect(sameName('Jean Dupont', 'DUPONT jean'), isTrue);
    expect(sameName('Jean Dupont', 'Jeanne Dupont'), isFalse);
    expect(sameName('', 'Jean Dupont'), isFalse);
  });

  test('un deuxième prénom de plus reste la même personne, un seul mot non', () {
    expect(sameName('Jean Paul Dupont', 'Jean Dupont'), isTrue);
    expect(sameName('Dupont', 'Jean Dupont'), isFalse);
  });

  test('un nom se range chez moi, chez un proche, ou reste inconnu', () {
    const vProfiles = [Profile(id: 'p1', name: 'Anne Martin')];

    final vMe = matchOwner('DUPONT Jean', 'Jean Dupont', vProfiles);
    expect(vMe.kind, OwnerKind.me);
    expect(vMe.ownerId, Profile.meId);

    final vRelative = matchOwner('Martin Anne', 'Jean Dupont', vProfiles);
    expect(vRelative.kind, OwnerKind.relative);
    expect(vRelative.ownerId, 'p1');

    expect(matchOwner('Luc Durand', 'Jean Dupont', vProfiles).kind, OwnerKind.unknown);
    expect(matchOwner('Luc Durand', null, vProfiles).kind, OwnerKind.unknown);
  });
}
