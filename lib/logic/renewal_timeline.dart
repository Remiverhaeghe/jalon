/// Ce qui se termine ou se renouvelle dans l'année : abonnements, préavis, garanties, fins de vie,
/// classé par urgence pour savoir quoi faire et quand.
library;

import 'agenda.dart';
import 'due.dart';
import 'item.dart';
import 'upcoming.dart';

/// L'urgence d'une échéance : ce mois-ci, dans les trois mois, plus tard dans l'année.
enum RenewalTier { urgent, soon, later }

class RenewalEntry {
  const RenewalEntry({required this.event, required this.days, required this.tier});

  final DueEvent event;
  final int days;
  final RenewalTier tier;
}

/// Les jours en deçà desquels une échéance est urgente, puis proche.
const renewalUrgentDays = 30;
const renewalSoonDays = 90;

/// Les échéances de renouvellement, de fin de garantie, de préavis, de fin de promotion et de fin
/// de vie dans les [pDays] jours, retards compris. L'entretien et le kilométrage n'y sont pas.
List<RenewalEntry> renewalTimeline(Iterable<JalonItem> pItems, DateTime pNow, {int pDays = 365}) =>
    [
      for (final vEvent in upcomingWithin(pItems, pNow, pDays))
        if (vEvent.kind != DueKind.maintenance && vEvent.kind != DueKind.mileage)
          RenewalEntry(
            event: vEvent,
            days: daysUntil(vEvent.date, pNow),
            tier: daysUntil(vEvent.date, pNow) <= renewalUrgentDays
                ? RenewalTier.urgent
                : daysUntil(vEvent.date, pNow) <= renewalSoonDays
                ? RenewalTier.soon
                : RenewalTier.later,
          ),
    ];
