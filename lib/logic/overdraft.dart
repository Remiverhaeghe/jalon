/// Découvert à venir : à partir du solde saisi et des paiements qui reviennent d'ici la fin du mois,
/// le jour où le compte passe sous zéro et le virement qui l'évite. Les revenus à venir ne sont pas
/// comptés (on ne sait pas quand ils arrivent) : c'est le pire cas.
library;

import 'statement_recurring.dart';

/// Résultat de la projection d'un solde.
class OverdraftForecast {
  const OverdraftForecast({
    required this.lowestCents,
    this.firstNegative,
    this.adviceCents = 0,
    this.upcomingCount = 0,
  });

  /// Plus bas solde atteint avant la fin du mois, en centimes.
  final int lowestCents;

  /// Premier jour où le solde passe sous zéro ; null sans découvert prévu.
  final DateTime? firstNegative;

  /// Virement conseillé pour rester à zéro, arrondi aux 10 € au-dessus ; 0 sans découvert.
  final int adviceCents;
  final int upcomingCount;

  bool get overdrawn => firstNegative != null;
}

/// Arrondi des virements conseillés : 10 €.
const overdraftStepCents = 1000;

/// Projette [pBalanceCents] à travers les [pUpcoming] (déjà limités à la fin du mois), du premier au
/// dernier paiement.
OverdraftForecast overdraftForecast(int pBalanceCents, Iterable<DetectedSubscription> pUpcoming) {
  final vPayments = [...pUpcoming]..sort((pA, pB) => pA.next.compareTo(pB.next));
  var vBalance = pBalanceCents;
  var vLowest = pBalanceCents;
  DateTime? vFirst;
  for (final vPayment in vPayments) {
    vBalance -= vPayment.cents;
    if (vBalance < vLowest) {
      vLowest = vBalance;
    }
    if (vBalance < 0) {
      vFirst ??= vPayment.next;
    }
  }
  final vNeed = vLowest < 0 ? -vLowest : 0;

  return OverdraftForecast(
    lowestCents: vLowest,
    firstNegative: vFirst,
    adviceCents: vNeed == 0 ? 0 : (vNeed / overdraftStepCents).ceil() * overdraftStepCents,
    upcomingCount: vPayments.length,
  );
}

/// Paiements qui reviennent après [pToday] et jusqu'à [pLastDay] inclus.
List<DetectedSubscription> paymentsUntil(
  Iterable<DetectedSubscription> pFound,
  DateTime pToday,
  DateTime pLastDay,
) => [
  for (final vFound in pFound)
    if (vFound.next.isAfter(pToday) && !vFound.next.isAfter(pLastDay)) vFound,
];
