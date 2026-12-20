/// Résumé d'un mois : les échéances qui tombent dans le mois, leur nombre et le total des
/// renouvellements d'abonnement qui ont un montant.
library;

import 'agenda.dart';

class MonthSummary {
  const MonthSummary({required this.events, required this.paymentsCents});

  /// Échéances du mois, la plus proche d'abord.
  final List<DueEvent> events;

  /// Total des renouvellements d'abonnement du mois qui ont un montant.
  final int paymentsCents;

  bool get isEmpty => events.isEmpty;
}

/// Les échéances de [pEvents] qui tombent dans le mois de [pMonth], quel que soit le jour.
MonthSummary monthSummary(Iterable<DueEvent> pEvents, DateTime pMonth) {
  final vInMonth = [
    for (final vEvent in pEvents)
      if (vEvent.date.year == pMonth.year && vEvent.date.month == pMonth.month) vEvent,
  ]..sort((pA, pB) => pA.date.compareTo(pB.date));
  final vPayments = vInMonth
      .where((pEvent) => pEvent.kind == DueKind.renewal)
      .fold(0, (pSum, pEvent) => pSum + (pEvent.item.amountCents ?? 0));

  return MonthSummary(events: vInMonth, paymentsCents: vPayments);
}
