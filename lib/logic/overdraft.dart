/// Découvert à venir : à partir du solde saisi et des paiements qui reviennent d'ici la fin du mois,
/// le jour où le compte passe sous zéro et le virement qui l'évite. Les revenus réguliers attendus
/// avant la fin du mois comptent à leur jour habituel ; sans eux, c'est le pire cas.
library;

import 'income_forecast.dart';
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
OverdraftForecast overdraftForecast(
  int pBalanceCents,
  Iterable<DetectedSubscription> pUpcoming, {
  Iterable<ExpectedIncome> pIncomes = const [],
}) {
  final vPayments = [...pUpcoming]..sort((pA, pB) => pA.next.compareTo(pB.next));
  final vEvents =
      <(DateTime, int)>[
        for (final vIncome in pIncomes) (vIncome.date, vIncome.income.cents),
        for (final vPayment in vPayments) (vPayment.next, -vPayment.cents),
      ]..sort((pA, pB) {
        final vByDay = pA.$1.compareTo(pB.$1);

        // Le même jour, les paiements passent avant les entrées : le pire cas.
        return vByDay != 0 ? vByDay : pA.$2.compareTo(pB.$2);
      });
  var vBalance = pBalanceCents;
  var vLowest = pBalanceCents;
  DateTime? vFirst;
  for (final vEvent in vEvents) {
    vBalance += vEvent.$2;
    if (vBalance < vLowest) {
      vLowest = vBalance;
    }
    if (vBalance < 0) {
      vFirst ??= vEvent.$1;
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

/// Jusqu'où le solde est projeté : trente jours après [pToday], sans s'arrêter à la fin du mois.
const overdraftHorizonDays = 30;

DateTime overdraftHorizon(DateTime pToday) =>
    DateTime(pToday.year, pToday.month, pToday.day + overdraftHorizonDays);

/// Paiements qui reviennent après [pToday] et jusqu'à [pLastDay] inclus.
List<DetectedSubscription> paymentsUntil(
  Iterable<DetectedSubscription> pFound,
  DateTime pToday,
  DateTime pLastDay,
) => [
  for (final vFound in pFound)
    if (vFound.next.isAfter(pToday) && !vFound.next.isAfter(pLastDay)) vFound,
];

/// Solde d'un jour de la courbe.
class BalancePoint {
  const BalancePoint({required this.day, required this.cents});

  final DateTime day;
  final int cents;
}

/// Le solde à la fin de chaque jour de [pToday] à [pLastDay] : paiements et entrées attendus
/// déduits ou ajoutés à leur date. Un seul point par jour.
List<BalancePoint> balanceCurve(
  int pBalanceCents,
  DateTime pToday,
  DateTime pLastDay,
  Iterable<DetectedSubscription> pUpcoming,
  Iterable<ExpectedIncome> pIncomes,
) {
  final rPoints = <BalancePoint>[];
  var vBalance = pBalanceCents;
  for (
    var vDay = DateTime(pToday.year, pToday.month, pToday.day);
    !vDay.isAfter(pLastDay);
    vDay = DateTime(vDay.year, vDay.month, vDay.day + 1)
  ) {
    for (final vPayment in pUpcoming) {
      if (vPayment.next == vDay) {
        vBalance -= vPayment.cents;
      }
    }
    for (final vIncome in pIncomes) {
      if (vIncome.date == vDay) {
        vBalance += vIncome.income.cents;
      }
    }
    rPoints.add(BalancePoint(day: vDay, cents: vBalance));
  }

  return rPoints;
}
