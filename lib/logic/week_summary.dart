/// Résumé des sept prochains jours : combien d'échéances, quels paiements d'abonnement tombent, et
/// la première à venir. Les échéances en retard ne comptent pas ici.
library;

import 'agenda.dart';
import 'due.dart';

/// Nombre de jours que couvre le résumé, aujourd'hui compris.
const weekSummaryDays = 7;

class WeekSummary {
  const WeekSummary({required this.count, required this.paymentsCents, this.first});

  /// Échéances de la semaine.
  final int count;

  /// Total des renouvellements d'abonnement de la semaine qui ont un montant.
  final int paymentsCents;

  /// La plus proche, ou null sans échéance.
  final DueEvent? first;

  bool get isEmpty => count == 0;
}

/// Le résumé des échéances [pEvents] dans les [weekSummaryDays] jours à partir de [pNow].
WeekSummary weekSummary(Iterable<DueEvent> pEvents, DateTime pNow) {
  final vInWeek = [
    for (final vEvent in pEvents)
      if (daysUntil(vEvent.date, pNow) >= 0 && daysUntil(vEvent.date, pNow) < weekSummaryDays)
        vEvent,
  ]..sort((pA, pB) => pA.date.compareTo(pB.date));
  final vPayments = vInWeek
      .where((pEvent) => pEvent.kind == DueKind.renewal)
      .fold(0, (pSum, pEvent) => pSum + (pEvent.item.amountCents ?? 0));

  return WeekSummary(count: vInWeek.length, paymentsCents: vPayments, first: vInWeek.firstOrNull);
}
