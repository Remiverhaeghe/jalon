/// Logement loué sans locataire : depuis quand, et ce que le loyer du dernier bail aurait rapporté
/// pendant ce temps. Une estimation à partir du dernier loyer saisi, jamais un chiffre déclaré.
library;

import 'due.dart';
import 'rental.dart';
import 'rental_lease.dart';

class Vacancy {
  const Vacancy({required this.since, required this.days, required this.lostRentCents});

  /// Premier jour sans locataire (le lendemain de la fin du dernier bail).
  final DateTime since;

  /// Jours écoulés depuis ce jour-là.
  final int days;

  /// Loyer du dernier bail, hors charges, au prorata des jours vacants.
  final int lostRentCents;
}

/// Vacance d'un logement à [pNow] : null quand un bail est en cours ou à venir, ou quand aucun bail
/// n'a jamais été saisi (on ne devine pas une vacance).
Vacancy? vacancyOf(RentalData pData, RentalUnit pUnit, DateTime pNow) {
  final vLeases = pData.leases.where((pLease) => pLease.unitId == pUnit.id).toList();
  if (vLeases.isEmpty || currentLease(vLeases, pUnit.id, pNow) != null) {
    return null;
  }
  final vToday = DateTime(pNow.year, pNow.month, pNow.day);
  if (vLeases.any((pLease) => pLease.start.isAfter(vToday))) {
    return null;
  }
  RentalLease? vLast;
  for (final vLease in vLeases) {
    final vEnd = vLease.end;
    if (vEnd == null) {
      return null;
    }
    if (vLast == null || vEnd.isAfter(vLast.end!)) {
      vLast = vLease;
    }
  }
  final vEnd = vLast!.end!;
  final vSince = DateTime(vEnd.year, vEnd.month, vEnd.day + 1);
  final vDays = daysUntil(vToday, vSince);
  if (vDays <= 0) {
    return null;
  }

  return Vacancy(
    since: vSince,
    days: vDays,
    lostRentCents: (vLast.rentCents * 12 * vDays / 365).round(),
  );
}
