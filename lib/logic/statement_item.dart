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
bool isTracked(DetectedSubscription pFound, Iterable<JalonItem> pItems) {
  final vKey = normalizeLabel(pFound.key).split(' ').where((pWord) => pWord.length > 2).toSet();
  if (vKey.isEmpty) {
    return false;
  }
  for (final vItem in pItems) {
    if (vItem.family != DueFamily.subscription) {
      continue;
    }
    final vName = normalizeLabel(vItem.name).split(' ').where((pWord) => pWord.length > 2).toSet();
    if (vName.isNotEmpty && (vName.every(vKey.contains) || vKey.every(vName.contains))) {
      return true;
    }
  }

  return false;
}
