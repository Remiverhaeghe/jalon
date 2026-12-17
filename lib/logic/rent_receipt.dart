/// Quittances de loyer : une par mois payé, avec ce qui a été réellement reçu et sa date. La loi
/// (article 21 de la loi du 6 juillet 1989) oblige le bailleur à la remettre gratuitement au
/// locataire qui la demande, et seulement pour un mois payé en entier : un mois impayé n'en a pas.
library;

import 'rental_lease.dart';
import 'rental_payments.dart';

/// Ce que dit une quittance : la période louée dans le mois, le loyer et les charges reçus, le jour
/// du paiement.
class RentReceipt {
  const RentReceipt({
    required this.month,
    required this.from,
    required this.to,
    required this.rentCents,
    required this.chargesCents,
    required this.receivedOn,
  });

  /// Premier jour du mois quittancé.
  final DateTime month;

  /// Premier et dernier jour loués dans le mois (le bail peut commencer ou finir en cours de mois).
  final DateTime from;
  final DateTime to;
  final int rentCents;
  final int chargesCents;
  final DateTime receivedOn;

  int get totalCents => rentCents + chargesCents;

  /// Nom du fichier PDF : « quittance-2026-03.pdf ».
  String get fileName => 'quittance-${month.year}-${month.month.toString().padLeft(2, '0')}.pdf';
}

/// Quittance du mois [pMonth] du bail [pLease] ; null quand le mois n'est pas payé ou hors du bail.
RentReceipt? rentReceipt(RentalLease pLease, List<RentPayment> pPayments, DateTime pMonth) {
  final vFirst = DateTime(pMonth.year, pMonth.month);
  final vLast = DateTime(pMonth.year, pMonth.month + 1, 0);
  final vEnd = pLease.end;
  if (pLease.start.isAfter(vLast) || (vEnd != null && vEnd.isBefore(vFirst))) {
    return null;
  }
  final vPayment = pPayments
      .where((pPay) => pPay.unitId == pLease.unitId && pPay.month == vFirst)
      .firstOrNull;
  if (vPayment == null) {
    return null;
  }

  return RentReceipt(
    month: vFirst,
    from: pLease.start.isAfter(vFirst) ? pLease.start : vFirst,
    to: vEnd != null && vEnd.isBefore(vLast) ? vEnd : vLast,
    rentCents: vPayment.rentCents,
    chargesCents: vPayment.chargesCents,
    receivedOn: vPayment.receivedOn,
  );
}

/// Quittances de tous les mois payés de l'année [pYear], de janvier à décembre.
List<RentReceipt> yearReceipts(RentalLease pLease, List<RentPayment> pPayments, int pYear) => [
  for (var vMonth = 1; vMonth <= 12; vMonth++)
    ?rentReceipt(pLease, pPayments, DateTime(pYear, vMonth)),
];
