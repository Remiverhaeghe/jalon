/// Contrôle des bulletins de salaire d'une année contre le revenu de l'avis d'impôt : le revenu
/// déclaré après l'abattement de 10 % tourne autour de 90 % du net payé, sans correspondre au centime.
/// Un écart net dit qu'un bulletin manque ou que l'avis ne correspond pas.
library;

import 'payslips.dart';
import 'tax_history.dart';

enum PayslipTaxState { unknown, ok, gap }

/// Nombre de bulletins de l'année à partir duquel le contrôle est fiable.
const payslipTaxMinimum = 10;

/// Rapport minimal et maximal du revenu de l'avis au net payé de l'année, en pour cent.
const payslipTaxLow = 70;
const payslipTaxHigh = 105;

typedef PayslipTaxCheck = ({PayslipTaxState state, int paidCents, int percent});

/// Compare le revenu de [pNotice] au net payé des bulletins de [pPayslips] de l'année du revenu.
PayslipTaxCheck payslipTaxCheck(TaxNotice pNotice, List<PayslipFacts> pPayslips) {
  final vYear = [
    for (final vOne in pPayslips)
      if (vOne.period.year == pNotice.year && vOne.netCents != null) vOne,
  ];
  final vMonths = {for (final vOne in vYear) vOne.period.month}.length;
  final vPaid = vYear.fold(0, (pSum, pOne) => pSum + pOne.netCents!);
  if (vMonths < payslipTaxMinimum || vPaid <= 0 || pNotice.incomeCents <= 0) {
    return (state: PayslipTaxState.unknown, paidCents: vPaid, percent: 0);
  }
  final vPercent = (pNotice.incomeCents * 100 / vPaid).round();

  return (
    state: vPercent >= payslipTaxLow && vPercent <= payslipTaxHigh
        ? PayslipTaxState.ok
        : PayslipTaxState.gap,
    paidCents: vPaid,
    percent: vPercent,
  );
}
