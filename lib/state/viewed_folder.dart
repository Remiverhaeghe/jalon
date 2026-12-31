import '../logic/profiles.dart';
import 'papers_controller.dart';

final _pending = <String>{};

/// Quand on regarde les papiers d'un proche qui n'a pas encore de dossier, son dossier se crée
/// seul, à son nom : changer de personne suffit pour voir ses documents. « Moi » n'est pas
/// concerné : son premier dossier naît avec le premier papier importé. Rend vrai si un dossier
/// vient d'être créé.
Future<bool> ensureViewedFolder(
  PapersController pPapers,
  ProfileView pView,
  List<Profile> pProfiles,
) async {
  final vOwner = pView.ownerId;
  if (vOwner == null || vOwner == Profile.meId) {
    return false;
  }
  bool has() => pPapers.folders.any((pFolder) => pFolder.ownerId == vOwner);
  final vName = pProfiles.where((pOne) => pOne.id == vOwner).firstOrNull?.name;
  if (vName == null || has() || !_pending.add(vOwner)) {
    return false;
  }
  try {
    if (has()) {
      return false;
    }
    await pPapers.addFolder(vName, pOwnerId: vOwner);

    return true;
  } finally {
    _pending.remove(vOwner);
  }
}
