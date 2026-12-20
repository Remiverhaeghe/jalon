/// Loyers retrouvés sur un relevé de compte : une entrée d'argent du montant du loyer (avec ou sans
/// les charges) pendant un mois couvert par un bail dont le loyer n'est pas encore noté reçu. Une
/// proposition à valider, jamais appliquée seule.
library;

import 'rental.dart';
import 'rental_lease.dart';
import 'rental_payments.dart';
import 'statement.dart';

/// Un loyer proposé : le bail, le mois payé et la ligne du relevé qui l'a payé.
class RentMatch {
  const RentMatch({required this.lease, required this.month, required this.line});

  final RentalLease lease;
  final DateTime month;
  final StatementLine line;

  /// Le loyer noté reçu que cette proposition créerait.
  RentPayment get payment => RentPayment(
    unitId: lease.unitId,
    month: month,
    receivedOn: line.date,
    rentCents: lease.rentCents,
    chargesCents: lease.chargesCents,
  );
}

/// Les loyers de [pData] retrouvés dans [pLines] : une proposition par logement et par mois, la
/// première entrée du bon montant l'emportant. Les mois déjà notés reçus et ceux hors bail sont
/// écartés.
List<RentMatch> matchRentPayments(List<StatementLine> pLines, RentalData pData) {
  final vSorted = [...pLines]..sort((pA, pB) => pA.date.compareTo(pB.date));
  final vSeen = <String>{};
  final rMatches = <RentMatch>[];
  for (final vLine in vSorted) {
    if (vLine.cents <= 0) {
      continue;
    }
    final vMonth = DateTime(vLine.date.year, vLine.date.month);
    for (final vLease in pData.leases) {
      final vAmounts = {vLease.rentCents, vLease.totalCents};
      final vKey = '${vLease.unitId}|$vMonth';
      final vEnd = vLease.end;
      final vCovered =
          !vMonth.isBefore(DateTime(vLease.start.year, vLease.start.month)) &&
          (vEnd == null || !vMonth.isAfter(DateTime(vEnd.year, vEnd.month)));
      final vAlready = pData.payments.any(
        (pPayment) => pPayment.unitId == vLease.unitId && pPayment.month == vMonth,
      );
      if (vCovered && !vAlready && vAmounts.contains(vLine.cents) && vSeen.add(vKey)) {
        rMatches.add(RentMatch(lease: vLease, month: vMonth, line: vLine));
      }
    }
  }

  return rMatches;
}
