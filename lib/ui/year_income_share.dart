import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/payslip_year_export.dart';
import '../logic/payslips.dart';
import '../logic/text_pdf.dart';
import '../logic/year_income.dart';
import '../storage/file_sharer.dart';

/// Les lignes du récapitulatif de l'année pour la déclaration : net imposable, impôt prélevé,
/// primes, impôt de l'avis et écart.
List<String> yearIncomeLines(
  AppLocalizations pTexts,
  YearIncome pIncome,
  String Function(int) pMoney,
) {
  final vSettlement = pIncome.settlementCents;

  return [
    pTexts.yearIncomeMonths(pIncome.months),
    if (pIncome.taxableCents != null)
      '${pTexts.yearIncomeTaxable} : ${pMoney(pIncome.taxableCents!)}',
    '${pTexts.yearIncomeWithheld} : ${pMoney(pIncome.withheldCents)}',
    if (pIncome.projectedWithheldCents != null)
      '${pTexts.yearIncomeProjected} : ${pMoney(pIncome.projectedWithheldCents!)}',
    if (pIncome.bonusCents > 0) '${pTexts.yearIncomeBonus} : ${pMoney(pIncome.bonusCents)}',
    if (pIncome.previousTaxCents != null)
      '${pTexts.yearIncomePrevious} : ${pMoney(pIncome.previousTaxCents!)}',
    if (pIncome.noticeTaxCents != null)
      '${pTexts.yearIncomeNotice} : ${pMoney(pIncome.noticeTaxCents!)}',
    if (vSettlement != null)
      '${vSettlement >= 0 ? pTexts.yearIncomeOver : pTexts.yearIncomeDue} : '
          '${pMoney(vSettlement.abs())}',
  ];
}

/// Écrit le récapitulatif de [pIncome] en PDF et le partage.
Future<void> shareYearIncome(
  BuildContext pContext, {
  required YearIncome pIncome,
  required FileSharer pSharer,
}) async {
  final vTexts = AppLocalizations.of(pContext);
  final vLanguage = Localizations.localeOf(pContext).languageCode;
  final vLines = yearIncomeLines(
    vTexts,
    pIncome,
    (pCents) => formatMoney(pCents, pLanguage: vLanguage),
  );
  final vBytes = await buildTextPdf(vTexts.yearIncomeShareTitle(pIncome.year), vLines);
  await pSharer.shareBytes('jalon-revenus-${pIncome.year}.pdf', vBytes, pMime: 'application/pdf');
}

/// Les lignes du récapitulatif des bulletins de [pYear] : un mois par ligne, puis les totaux.
List<String> payslipYearLines(
  AppLocalizations pTexts,
  int pYear,
  List<PayslipFacts> pSlips,
  String Function(int) pMoney,
  String pLanguage,
) {
  final vRows = payslipYearRows(pYear, pSlips);
  final vTotals = payslipYearTotals(vRows);
  String part(String pLabel, int? pCents) => pCents == null ? '' : ' · $pLabel ${pMoney(pCents)}';

  return [
    for (final vRow in vRows)
      DateFormat.MMMM(pLanguage).format(DateTime(pYear, vRow.month)) +
          part(pTexts.jobGross, vRow.grossCents) +
          part(pTexts.yearIncomeTaxable, vRow.taxableCents) +
          part(pTexts.simNet, vRow.netCents) +
          (vRow.bonusCents > 0 ? part(pTexts.yearIncomeBonus, vRow.bonusCents) : ''),
    '',
    '${pTexts.yearIncomeTotals(vTotals.months)} : ${pMoney(vTotals.grossCents)} · '
        '${pMoney(vTotals.taxableCents)} · ${pMoney(vTotals.netCents)}',
  ];
}

/// Écrit les bulletins de [pYear] en un seul PDF et le partage.
Future<void> shareYearPayslips(
  BuildContext pContext, {
  required int pYear,
  required List<PayslipFacts> pSlips,
  required FileSharer pSharer,
}) async {
  final vTexts = AppLocalizations.of(pContext);
  final vLanguage = Localizations.localeOf(pContext).languageCode;
  final vLines = payslipYearLines(
    vTexts,
    pYear,
    pSlips,
    (pCents) => formatMoney(pCents, pLanguage: vLanguage),
    vLanguage,
  );
  final vBytes = await buildTextPdf(vTexts.yearPayslipsShareTitle(pYear), vLines);
  await pSharer.shareBytes('jalon-bulletins-$pYear.pdf', vBytes, pMime: 'application/pdf');
}
