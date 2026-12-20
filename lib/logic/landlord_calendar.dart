/// Calendrier du bailleur : ce qui arrive, bail par bail, dans l'année qui vient et ce qui est en
/// retard depuis moins de deux mois : révision du loyer, attestation d'assurance du locataire, fin
/// de bail et date limite de restitution du dépôt de garantie.
library;

import 'rental.dart';
import 'rental_lease.dart';

enum LandlordEventKind { revision, insurance, leaseEnd, depositDeadline }

class LandlordEvent {
  const LandlordEvent({
    required this.kind,
    required this.date,
    required this.unitId,
    required this.tenant,
  });

  final LandlordEventKind kind;
  final DateTime date;
  final String unitId;
  final String tenant;
}

/// Jours de retard au-delà desquels un événement passé n'est plus montré.
const landlordOverdueDays = 60;

/// Événements à venir ou récemment passés de [pData] à la date [pNow], dans l'ordre des dates.
/// [pHorizonDays] est la durée regardée vers l'avant.
List<LandlordEvent> landlordCalendar(RentalData pData, DateTime pNow, {int pHorizonDays = 365}) {
  final vToday = DateTime(pNow.year, pNow.month, pNow.day);
  final vFrom = vToday.subtract(const Duration(days: landlordOverdueDays));
  final vTo = vToday.add(Duration(days: pHorizonDays));
  final rEvents = <LandlordEvent>[];
  void add(LandlordEventKind pKind, DateTime? pDate, RentalLease pLease) {
    if (pDate != null && !pDate.isBefore(vFrom) && !pDate.isAfter(vTo)) {
      rEvents.add(
        LandlordEvent(kind: pKind, date: pDate, unitId: pLease.unitId, tenant: pLease.tenant),
      );
    }
  }

  for (final vLease in pData.leases) {
    final vEnd = vLease.end;
    if (vEnd == null) {
      if (vLease.irl != null) {
        add(LandlordEventKind.revision, nextAnniversary(vLease, pNow), vLease);
      }
      add(LandlordEventKind.insurance, vLease.tenantInsuranceUntil, vLease);
    } else {
      add(LandlordEventKind.leaseEnd, vEnd, vLease);
      if (vLease.depositCents > 0) {
        add(
          LandlordEventKind.depositDeadline,
          depositDeadline(vLease, pConforming: true),
          vLease,
        );
      }
    }
  }
  rEvents.sort((pA, pB) => pA.date.compareTo(pB.date));

  return rEvents;
}
