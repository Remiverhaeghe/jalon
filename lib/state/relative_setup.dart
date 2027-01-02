import '../logic/owner_match.dart';
import '../logic/people.dart';
import '../logic/profiles.dart';
import '../logic/relative_role.dart';
import 'papers_controller.dart';
import 'settings_controller.dart';

/// Ce que l'ajout d'un proche a créé tout seul.
typedef RelativeSetup = ({bool folder, bool card});

/// Met en place un proche qui vient d'être ajouté : son dossier de papiers à son nom (s'il n'en a
/// pas) et sa fiche contact préremplie (nom, prénom, naissance, lien), sauf si une fiche de même nom
/// existe déjà. Rien n'est écrasé.
Future<RelativeSetup> setUpRelative({
  required SettingsController pSettings,
  required PapersController pPapers,
  required Profile pProfile,
}) async {
  var vFolder = false;
  if (!pPapers.folders.any((pOne) => pOne.ownerId == pProfile.id)) {
    await pPapers.addFolder(pProfile.name, pOwnerId: pProfile.id);
    vFolder = true;
  }
  var vCard = false;
  if (pProfile.name.trim().isNotEmpty &&
      !pSettings.people.any((pOne) => sameName(pOne.displayName, pProfile.name))) {
    await pSettings.setPerson(
      Person(
        id: 'r${pProfile.id}',
        role: personRoleOf(pProfile.relation),
        lastName: pProfile.lastName,
        firstName: pProfile.firstName,
        birthDate: pProfile.birthDate,
      ),
    );
    vCard = true;
  }

  return (folder: vFolder, card: vCard);
}
