/// Ce qui manque dans les proches : un contact (banque, locataire, bailleur, professionnel) sans
/// aucun numéro de téléphone, et un dossier de la famille qui n'a pas de fiche. Rien n'est écrit
/// dans un journal.
library;

import 'owner_match.dart';
import 'papers.dart';
import 'people.dart';

enum PeopleAlertKind { contactNoPhone, folderNoPerson }

class PeopleAlert {
  const PeopleAlert({required this.kind, required this.id, required this.name});

  final PeopleAlertKind kind;

  /// L'identifiant de la fiche (contact sans téléphone) ou du dossier (dossier sans fiche).
  final String id;
  final String name;
}

/// Les alertes des proches : d'abord les dossiers de la famille sans fiche, puis les contacts sans
/// téléphone. Un dossier « moi » (sans propriétaire) n'est jamais signalé : seule la famille l'est.
List<PeopleAlert> peopleAlerts(List<Person> pPeople, List<PaperFolder> pFolders) => [
  for (final vFolder in pFolders)
    if (vFolder.ownerId.isNotEmpty &&
        vFolder.name.trim().isNotEmpty &&
        !pPeople.any((pPerson) => sameName(pPerson.displayName, vFolder.name)))
      PeopleAlert(kind: PeopleAlertKind.folderNoPerson, id: vFolder.id, name: vFolder.name.trim()),
  for (final vPerson in sortedPeople(pPeople))
    if (isContactRole(vPerson.role) &&
        vPerson.displayName.isNotEmpty &&
        vPerson.phone.trim().isEmpty &&
        vPerson.mobile.trim().isEmpty)
      PeopleAlert(
        kind: PeopleAlertKind.contactNoPhone,
        id: vPerson.id,
        name: vPerson.displayName,
      ),
];
