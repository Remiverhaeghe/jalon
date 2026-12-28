/// Rapprochement d'une facture lue avec un abonnement déjà suivi : même fournisseur, nouveau
/// montant. Rien n'est créé : seul un élément qui porte déjà le nom du fournisseur est mis à jour.
library;

import 'due.dart';
import 'item.dart';
import 'statement.dart';

/// L'abonnement de [pItems] qui porte le nom de [pVendor] (l'un contient l'autre, trois lettres au
/// moins) ; null quand aucun ne correspond ou quand plusieurs correspondent (on ne devine pas).
JalonItem? matchSubscriptionByVendor(List<JalonItem> pItems, String pVendor) {
  final vVendor = normalizeLabel(pVendor).trim();
  if (vVendor.length < 3) {
    return null;
  }
  final vFound = <JalonItem>[
    for (final vItem in pItems)
      if (vItem.family == DueFamily.subscription && !vItem.stopped && _same(vItem.name, vVendor))
        vItem,
  ];

  return vFound.length == 1 ? vFound.single : null;
}

bool _same(String pName, String pVendor) {
  final vName = normalizeLabel(pName).trim();

  return vName.length >= 3 && (vName.contains(pVendor) || pVendor.contains(vName));
}
