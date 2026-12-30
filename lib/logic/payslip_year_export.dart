/// Les bulletins d'une année en une liste mois par mois avec les totaux, pour un dossier de prêt ou
/// de location : des chiffres lus, pas les bulletins eux-mêmes.
library;

import 'payslips.dart';

class PayslipYearRow {
  const PayslipYearRow({
    required this.month,
    this.grossCents,
    this.taxableCents,
    this.netCents,
    this.bonusCents = 0,
  });

  final int month;
  final int? grossCents;
  final int? taxableCents;
  final int? netCents;
  final int bonusCents;
}

class PayslipYearTotals {
  const PayslipYearTotals({
    required this.months,
    required this.grossCents,
    required this.taxableCents,
    required this.netCents,
    required this.bonusCents,
  });

  final int months;
  final int grossCents;
  final int taxableCents;
  final int netCents;
  final int bonusCents;
}

/// Une ligne par mois de [pYear] qui a un bulletin, de janvier à décembre ; deux bulletins du même
/// mois ne laissent que le dernier lu.
List<PayslipYearRow> payslipYearRows(int pYear, List<PayslipFacts> pSlips) {
  final vByMonth = <int, PayslipFacts>{
    for (final vSlip in pSlips)
      if (vSlip.period.year == pYear) vSlip.period.month: vSlip,
  };
  final vMonths = vByMonth.keys.toList()..sort();

  return [
    for (final vMonth in vMonths)
      PayslipYearRow(
        month: vMonth,
        grossCents: vByMonth[vMonth]!.grossCents,
        taxableCents: vByMonth[vMonth]!.taxableCents,
        netCents: vByMonth[vMonth]!.netCents,
        bonusCents: vByMonth[vMonth]!.bonusCents,
      ),
  ];
}

/// Les totaux des lignes ; un montant absent compte pour zéro.
PayslipYearTotals payslipYearTotals(List<PayslipYearRow> pRows) => PayslipYearTotals(
  months: pRows.length,
  grossCents: pRows.fold(0, (pSum, pOne) => pSum + (pOne.grossCents ?? 0)),
  taxableCents: pRows.fold(0, (pSum, pOne) => pSum + (pOne.taxableCents ?? 0)),
  netCents: pRows.fold(0, (pSum, pOne) => pSum + (pOne.netCents ?? 0)),
  bonusCents: pRows.fold(0, (pSum, pOne) => pSum + pOne.bonusCents),
);
