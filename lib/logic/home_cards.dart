/// Cartes de l'accueil que l'on peut ranger et masquer : l'ordre et ce qui est caché se gardent
/// dans les réglages, les cartes inconnues d'une sauvegarde plus ancienne ou plus récente sont
/// ignorées.
library;

enum HomeCard { tax, week, rental, budget }

/// Les cartes dans l'ordre choisi [pSaved] (noms enregistrés) ; celles que le choix ne cite pas
/// suivent dans l'ordre d'origine, les noms inconnus et les doublons sont écartés.
List<HomeCard> orderedCards(Object? pSaved) {
  final rOrder = <HomeCard>[];
  if (pSaved is List<Object?>) {
    for (final vName in pSaved) {
      for (final vCard in HomeCard.values) {
        if (vCard.name == vName && !rOrder.contains(vCard)) {
          rOrder.add(vCard);
        }
      }
    }
  }
  for (final vCard in HomeCard.values) {
    if (!rOrder.contains(vCard)) {
      rOrder.add(vCard);
    }
  }

  return rOrder;
}

/// Cartes masquées d'après les noms enregistrés [pSaved].
Set<HomeCard> hiddenCards(Object? pSaved) => {
  if (pSaved is List<Object?>)
    for (final vCard in HomeCard.values)
      if (pSaved.contains(vCard.name)) vCard,
};
