import 'due.dart';
import 'item.dart';
import 'statement.dart';
import 'statement_recurring.dart';

/// Nom lisible d'un commerçant d'après sa clé : « streaming test » devient « Streaming test ».
String nameFromKey(String pKey) =>
    pKey.isEmpty ? pKey : '${pKey[0].toUpperCase()}${pKey.substring(1)}';

/// L'abonnement à créer pour un paiement repéré dans un relevé : montant du dernier paiement,
/// rythme et prochaine date déduits.
JalonItem itemFromDetected(DetectedSubscription pFound, String pId) => JalonItem(
  id: pId,
  family: DueFamily.subscription,
  name: nameFromKey(pFound.key),
  amountCents: pFound.cents,
  period: pFound.period,
  renewal: pFound.next,
);

/// Vrai quand un abonnement déjà saisi porte le même nom que le paiement repéré : tous les mots
/// de l'un se retrouvent dans l'autre.
bool isTracked(DetectedSubscription pFound, Iterable<JalonItem> pItems) =>
    matchingItem(pFound, pItems) != null;

bool _sameName(DetectedSubscription pFound, JalonItem pItem) {
  if (pItem.family != DueFamily.subscription) {
    return false;
  }
  final vKey = normalizeLabel(pFound.key).split(' ').where((pWord) => pWord.length > 2).toSet();
  final vName = normalizeLabel(pItem.name).split(' ').where((pWord) => pWord.length > 2).toSet();

  return vKey.isNotEmpty &&
      vName.isNotEmpty &&
      (vName.every(vKey.contains) || vKey.every(vName.contains));
}

/// L'abonnement déjà saisi qui porte le nom du paiement repéré, ou null.
JalonItem? matchingItem(DetectedSubscription pFound, Iterable<JalonItem> pItems) {
  for (final vItem in pItems) {
    if (_sameName(pFound, vItem)) {
      return vItem;
    }
  }

  return null;
}

/// Un abonnement saisi dont le prix prélevé n'est plus celui noté.
class PriceDrift {
  const PriceDrift({required this.item, required this.found});

  final JalonItem item;
  final DetectedSubscription found;

  /// Écart par paiement, en centimes : positif quand le prélèvement est plus cher que la fiche.
  int get gapCents => found.cents - (item.amountCents ?? found.cents);
}

/// Les abonnements saisis dont le dernier prélèvement diffère du montant noté (plus de 1 %).
List<PriceDrift> priceDrifts(Iterable<DetectedSubscription> pFound, Iterable<JalonItem> pItems) {
  final rDrifts = <PriceDrift>[];
  for (final vFound in pFound) {
    final vItem = matchingItem(vFound, pItems);
    final vNoted = vItem?.amountCents;
    if (vItem == null || vNoted == null || vNoted <= 0) {
      continue;
    }
    if ((vFound.cents - vNoted).abs() * 100 > vNoted) {
      rDrifts.add(PriceDrift(item: vItem, found: vFound));
    }
  }

  return rDrifts;
}
