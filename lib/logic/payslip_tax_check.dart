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

/// Rapport attendu, en pour cent, du revenu de l'avis au net imposable cumulé de décembre : le
/// revenu déclaré vaut le net imposable moins l'abattement de 10 %, à cinq points près.
const payslipTaxableLow = 85;
const payslipTaxableHigh = 95;

typedef PayslipTaxableCheck = ({PayslipTaxState state, int taxableCents, int percent});

/// Compare le revenu de [pNotice] au net imposable cumulé lu sur le bulletin de décembre de l'année
/// du revenu ; inconnu sans ce bulletin. Plus juste que le net payé, qui ne compte pas les mêmes
/// éléments.
PayslipTaxableCheck payslipTaxableCheck(TaxNotice pNotice, List<PayslipFacts> pPayslips) {
  final vDecember = [
    for (final vOne in pPayslips)
      if (vOne.period.year == pNotice.year &&
          vOne.period.month == 12 &&
          (vOne.yearTaxableCents ?? 0) > 0)
        vOne,
  ].firstOrNull;
  final vTaxable = vDecember?.yearTaxableCents ?? 0;
  if (vTaxable <= 0 || pNotice.incomeCents <= 0) {
    return (state: PayslipTaxState.unknown, taxableCents: vTaxable, percent: 0);
  }
  final vPercent = (pNotice.incomeCents * 100 / vTaxable).round();

  return (
    state: vPercent >= payslipTaxableLow && vPercent <= payslipTaxableHigh
        ? PayslipTaxState.ok
        : PayslipTaxState.gap,
    taxableCents: vTaxable,
    percent: vPercent,
  );
}
