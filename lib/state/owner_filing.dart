import '../logic/owner_match.dart';
import '../logic/papers.dart';
import '../logic/profiles.dart';
import 'my_name_store.dart';
import 'papers_controller.dart';
import 'settings_controller.dart';

/// À qui ranger un papier dont le nom est lu : [ownerId], et le proche créé pour l'occasion.
class OwnerFiling {
  const OwnerFiling(this.ownerId, this.created);

  final String ownerId;
  final Profile? created;
}

/// Trouve le propriétaire du nom [pName] : « moi », un proche connu, ou un nouveau proche créé
/// d'office. Sans réglages, tout reste à « moi ».
Future<OwnerFiling> ownerForName(
  SettingsController? pSettings,
  PapersController pPapers,
  String pName,
) async {
  // Tant que « Qui suis-je ? » n'a pas de réponse, on ne sait pas distinguer « moi » d'un proche
  if (pSettings == null || pSettings.myName == null) {
    return const OwnerFiling(Profile.meId, null);
  }
  final vMatch = matchOwner(pName, pSettings.myName, pSettings.profiles);
  if (vMatch.kind != OwnerKind.unknown) {
    return OwnerFiling(vMatch.ownerId, null);
  }
  final vProfile = Profile(id: pPapers.newId(), name: pName.trim());
  await pSettings.setProfile(vProfile);

  return OwnerFiling(vProfile.id, vProfile);
}

/// Crée le dossier de la personne lue sur un papier, rangé chez son propriétaire : « moi », un
/// proche connu, ou un nouveau proche créé d'office.
Future<PaperFolder> folderForName(
  SettingsController? pSettings,
  PapersController pPapers,
  String pName,
) async {
  final vFiling = await ownerForName(pSettings, pPapers, pName);

  return pPapers.addFolder(pName, pOwnerId: vFiling.ownerId);
}
