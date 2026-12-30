/// Rangement des dossiers de papiers par personne : moi d'abord, puis les proches dans l'ordre de
/// leur liste. Un dossier dont le propriétaire n'existe plus retombe chez moi.
library;

import 'papers.dart';
import 'profiles.dart';

/// Les dossiers d'une personne.
class FolderGroup {
  const FolderGroup({required this.ownerId, required this.folders});

  final String ownerId;
  final List<PaperFolder> folders;
}

/// Groupes non vides de [pFolders], dans l'ordre moi puis [pProfiles].
List<FolderGroup> groupFoldersByOwner(List<PaperFolder> pFolders, List<Profile> pProfiles) {
  final vKnown = {Profile.meId, for (final vProfile in pProfiles) vProfile.id};
  final vOrder = [Profile.meId, for (final vProfile in pProfiles) vProfile.id];
  final rGroups = <FolderGroup>[];
  for (final vOwner in vOrder) {
    final vFolders = [
      for (final vFolder in pFolders)
        if (vFolder.ownerId == vOwner ||
            (vOwner == Profile.meId && !vKnown.contains(vFolder.ownerId)))
          vFolder,
    ];
    if (vFolders.isNotEmpty) {
      rGroups.add(FolderGroup(ownerId: vOwner, folders: vFolders));
    }
  }

  return rGroups;
}
