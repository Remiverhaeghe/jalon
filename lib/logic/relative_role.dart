/// Le rôle de la fiche contact qui correspond au lien d'un proche avec « moi ».
library;

import 'people.dart';
import 'profiles.dart';

PersonRole personRoleOf(ProfileRelation? pRelation) => switch (pRelation) {
  ProfileRelation.spouse => PersonRole.spouse,
  ProfileRelation.child => PersonRole.child,
  ProfileRelation.sibling => PersonRole.sibling,
  ProfileRelation.parent => PersonRole.parent,
  ProfileRelation.other || null => PersonRole.family,
};
