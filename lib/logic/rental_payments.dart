/// Loyers reçus mois par mois : chaque mois du bail est payé, en retard (rien reçu après le 10) ou
/// à venir. Les loyers reçus d'une année font le total déclaré (ligne 211, hors charges).
library;

import 'item.dart';
import 'rental_lease.dart';

/// Jour du mois après lequel un loyer non reçu est en retard.
const rentLateDay = 10;

/// Un loyer reçu : le mois qu'il paie, le jour où il est arrivé et ce qu'il couvre.
class RentPayment {
  const RentPayment({
    required this.unitId,
    required this.month,
    required this.receivedOn,
    required this.rentCents,
    this.chargesCents = 0,
  });

  final String unitId;

  /// Premier jour du mois payé.
  final DateTime month;
  final DateTime receivedOn;
  final int rentCents;
  final int chargesCents;

  Map<String, Object?> toJson() => {
    'unit': unitId,
    'month': dateToJson(month),
    'received': dateToJson(receivedOn),
    'rent': rentCents,
    if (chargesCents != 0) 'charges': chargesCents,
  };

  static RentPayment? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vUnit = pJson['unit'];
    final vMonth = dateFromJson(pJson['month']);
    final vReceived = dateFromJson(pJson['received']);
    final vRent = pJson['rent'];
    final vCharges = pJson['charges'];
    if (vUnit is! String || vMonth == null || vReceived == null || vRent is! int) {
      return null;
    }

    return RentPayment(
      unitId: vUnit,
      month: DateTime(vMonth.year, vMonth.month),
      receivedOn: vReceived,
      rentCents: vRent,
      chargesCents: vCharges is int ? vCharges : 0,
    );
  }
}

enum RentStatus { paid, late, due, outside }

/// État du loyer d'un mois : hors bail, payé, en retard (après le [rentLateDay] sans paiement) ou à
/// venir.
RentStatus rentStatus(
  RentalLease pLease,
  List<RentPayment> pPayments,
  DateTime pMonth,
  DateTime pNow,
) {
  final vFirst = DateTime(pMonth.year, pMonth.month);
  final vLast = DateTime(pMonth.year, pMonth.month + 1, 0);
  final vEnd = pLease.end;
  if (pLease.start.isAfter(vLast) || (vEnd != null && vEnd.isBefore(vFirst))) {
    return RentStatus.outside;
  }
  if (pPayments.any((pPay) => pPay.unitId == pLease.unitId && pPay.month == vFirst)) {
    return RentStatus.paid;
  }

  return pNow.isAfter(DateTime(vFirst.year, vFirst.month, rentLateDay, 23, 59))
      ? RentStatus.late
      : RentStatus.due;
}

/// Mois en retard d'un bail jusqu'à [pNow], du plus ancien au plus récent.
List<DateTime> lateMonths(RentalLease pLease, List<RentPayment> pPayments, DateTime pNow) {
  final rMonths = <DateTime>[];
  for (
    var vMonth = DateTime(pLease.start.year, pLease.start.month);
    !vMonth.isAfter(pNow);
    vMonth = DateTime(vMonth.year, vMonth.month + 1)
  ) {
    if (rentStatus(pLease, pPayments, vMonth, pNow) == RentStatus.late) {
      rMonths.add(vMonth);
    }
  }

  return rMonths;
}

/// Loyers reçus d'un logement pour l'année, hors charges ; null sans aucun paiement noté.
int? rentsReceived(List<RentPayment> pPayments, String pUnitId, int pYear) {
  final vYear = pPayments.where((pPay) => pPay.unitId == pUnitId && pPay.month.year == pYear);

  return vYear.isEmpty ? null : vYear.fold<int>(0, (pSum, pPay) => pSum + pPay.rentCents);
}
