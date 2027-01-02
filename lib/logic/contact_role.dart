/// Qui est, pour l'appli, une personne lue sur un papier sans être du foyer : la conseillère de la
/// banque, le locataire, le notaire. Ces personnes ont une fiche contact, jamais un dossier ni un
/// profil : elles ne servent pas à trier les papiers.
library;

import 'owner_match.dart';
import 'people.dart';
import 'papers.dart';

enum ContactKind { banker, tenant, landlord, professional }

final _banker = RegExp(
  r'conseill|banquier|charge[e]? de clientele|charge[e]? d affaires|gestionnaire|'
  r'agence bancaire|interlocuteur',
);
final _tenant = RegExp(r'locataire|preneur');
final _landlord = RegExp(r'bailleur|loueur|proprietaire|gerant|syndic');
final _professional = RegExp(
  r'notaire|avocat|medecin|docteur|\bdr\b|courtier|assureur|expert|comptable|huissier|'
  r'directeur|directrice|agent\b',
);

/// Le rôle du nom [pName] d'après les lignes qui l'entourent dans [pPlainLines] (le texte du papier
/// ligne à ligne, sans accent ni majuscule) : la sienne, les deux d'avant, celle d'après ; null
/// quand rien ne dit que ce n'est pas une personne du foyer.
/// Sur une quittance de loyer, un nom qui n'est pas du foyer est le locataire.
ContactKind? contactKindOf(List<String> pPlainLines, String pName, {PaperKind? pKind}) {
  final vWords = nameWords(pName);
  final vLines = pPlainLines;
  for (var vIndex = 0; vIndex < vLines.length; vIndex++) {
    final vLineWords = nameWords(vLines[vIndex]);
    if (vWords.isEmpty || !vLineWords.containsAll(vWords)) {
      continue;
    }
    final vFrom = vIndex >= 2 ? vIndex - 2 : 0;
    final vTo = vIndex + 2 < vLines.length ? vIndex + 2 : vLines.length;
    final vWindow = vLines.sublist(vFrom, vTo).join(' ');
    if (_banker.hasMatch(vWindow)) {
      return ContactKind.banker;
    }
    if (_tenant.hasMatch(vWindow)) {
      return ContactKind.tenant;
    }
    if (_landlord.hasMatch(vWindow)) {
      return ContactKind.landlord;
    }
    if (_professional.hasMatch(vWindow)) {
      return ContactKind.professional;
    }
    break;
  }

  return pKind == PaperKind.rentReceipt ? ContactKind.tenant : null;
}

/// Le lien de la fiche contact créée pour un [ContactKind].
PersonRole personRoleOf(ContactKind pKind) => switch (pKind) {
  ContactKind.banker => PersonRole.banker,
  ContactKind.tenant => PersonRole.tenant,
  ContactKind.landlord => PersonRole.landlord,
  ContactKind.professional => PersonRole.professional,
};
