import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/people.dart';
import 'package:jalon/logic/profiles.dart';
import 'package:jalon/logic/relative_role.dart';

void main() {
  test('chaque lien donne son rôle de fiche, et un lien inconnu donne « famille »', () {
    expect(personRoleOf(ProfileRelation.spouse), PersonRole.spouse);
    expect(personRoleOf(ProfileRelation.child), PersonRole.child);
    expect(personRoleOf(ProfileRelation.sibling), PersonRole.sibling);
    expect(personRoleOf(ProfileRelation.parent), PersonRole.parent);
    expect(personRoleOf(ProfileRelation.other), PersonRole.family);
    expect(personRoleOf(null), PersonRole.family);
  });
}
