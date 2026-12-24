/// Envoi automatique de la sauvegarde vers le PC de la maison, une fois par semaine : réglage
/// (activé, clé publique du chiffrement, date du dernier envoi) et règle qui dit quand envoyer.
///
/// Le réglage ne contient que la clé publique : le téléphone peut chiffrer la sauvegarde mais pas
/// la relire. Il ne part dans aucune sauvegarde.
library;

import 'dart:convert';

/// Jours entre deux envois.
const weeklySendDays = 7;

/// Jours sans envoi réussi à partir desquels l'accueil le signale.
const weeklySendLateDays = 21;

class WeeklySend {
  const WeeklySend({this.enabled = false, this.publicKey = '', this.lastSent});

  final bool enabled;
  final String publicKey;
  final DateTime? lastSent;

  /// Prêt à envoyer : activé et chiffré par une clé publique.
  bool get isReady => enabled && publicKey.isNotEmpty;

  WeeklySend copyWith({bool? enabled, String? publicKey, DateTime? lastSent}) => WeeklySend(
    enabled: enabled ?? this.enabled,
    publicKey: publicKey ?? this.publicKey,
    lastSent: lastSent ?? this.lastSent,
  );
}

String weeklySendJson(WeeklySend pSend) => const JsonEncoder.withIndent('  ').convert({
  'version': 1,
  'enabled': pSend.enabled,
  'publicKey': pSend.publicKey,
  if (pSend.lastSent != null) 'lastSent': pSend.lastSent!.toIso8601String(),
});

/// Relit le fichier ; un fichier abîmé redonne un réglage éteint.
WeeklySend parseWeeklySend(String pText) {
  try {
    final vDecoded = jsonDecode(pText);
    if (vDecoded is! Map<String, Object?>) {
      return const WeeklySend();
    }
    final vKey = vDecoded['publicKey'];
    final vLast = vDecoded['lastSent'];

    return WeeklySend(
      enabled: vDecoded['enabled'] == true,
      publicKey: vKey is String ? vKey : '',
      lastSent: vLast is String ? DateTime.tryParse(vLast) : null,
    );
  } on FormatException {
    return const WeeklySend();
  }
}

/// Vrai quand l'envoi est prêt et que le dernier date d'au moins une semaine (ou n'a jamais eu
/// lieu). Une date dans le futur (horloge changée) compte comme à refaire.
bool weeklySendDue(WeeklySend pSend, DateTime pNow) {
  if (!pSend.isReady) {
    return false;
  }
  final vLast = pSend.lastSent;

  return vLast == null || vLast.isAfter(pNow) || pNow.difference(vLast).inDays >= weeklySendDays;
}

/// Nombre de jours sans envoi réussi quand l'envoi est actif et en retard de trois semaines ou
/// plus ; null sinon. Un envoi jamais fait n'est pas « en retard » : il vient d'être activé.
int? weeklySendLateBy(WeeklySend pSend, DateTime pNow) {
  final vLast = pSend.lastSent;
  if (!pSend.isReady || vLast == null || vLast.isAfter(pNow)) {
    return null;
  }
  final vDays = pNow.difference(vLast).inDays;

  return vDays >= weeklySendLateDays ? vDays : null;
}

/// État de l'envoi vers le PC d'un coup d'œil : à jour, en retard ou silencieux.
enum SendLevel { fresh, late, silent }

/// Niveau de l'envoi : à jour jusqu'à une semaine, en retard jusqu'à trois semaines, silencieux
/// au-delà. Un envoi jamais fait est en retard (il vient d'être activé) ; null quand l'envoi n'est
/// pas prêt. Une date dans le futur (horloge changée) compte comme en retard.
SendLevel? sendLevelOf(WeeklySend pSend, DateTime pNow) {
  final vLast = pSend.lastSent;
  if (!pSend.isReady) {
    return null;
  }
  if (vLast == null || vLast.isAfter(pNow)) {
    return SendLevel.late;
  }
  final vDays = pNow.difference(vLast).inDays;
  if (vDays >= weeklySendLateDays) {
    return SendLevel.silent;
  }

  return vDays >= weeklySendDays ? SendLevel.late : SendLevel.fresh;
}

/// Niveau de la dernière récupération réussie sur le PC, avec les mêmes seuils que l'envoi : à jour
/// jusqu'à une semaine, en retard jusqu'à trois, silencieux au-delà. Null tant qu'il n'y en a pas
/// eu ; une date dans le futur compte comme en retard.
SendLevel? fetchLevelOf(DateTime? pLastFetch, DateTime pNow) {
  if (pLastFetch == null) {
    return null;
  }
  if (pLastFetch.isAfter(pNow)) {
    return SendLevel.late;
  }
  final vDays = pNow.difference(pLastFetch).inDays;
  if (vDays >= weeklySendLateDays) {
    return SendLevel.silent;
  }

  return vDays >= weeklySendDays ? SendLevel.late : SendLevel.fresh;
}

