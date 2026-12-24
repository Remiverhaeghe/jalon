import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/text_pdf.dart';
import '../logic/year_budget.dart';
import '../logic/year_wheel.dart';
import '../storage/file_sharer.dart';

/// Écrit la roue de l'année en PDF (payé, reste à payer, puis chaque grosse dépense par date) et
/// le partage.
Future<void> shareYearWheel(
  BuildContext pContext, {
  required List<BigExpense> pExpenses,
  required int pYear,
  required DateTime pNow,
  required FileSharer pSharer,
}) async {
  final vTexts = AppLocalizations.of(pContext);
  final vLocale = Localizations.localeOf(pContext);
  final vWheel = yearWheelOf(pExpenses, pYear, pNow);
  String money(int pCents) => formatMoney(pCents, pLanguage: vLocale.languageCode);
  final vDay = DateFormat.MMMd(vLocale.toString());
  final vLines = [
    vTexts.yearWheelPdfPaid(money(vWheel.paidCents)),
    vTexts.yearWheelPdfComing(money(vWheel.comingCents)),
    '',
    for (final vExpense in pExpenses)
      '${vDay.format(vExpense.date)} : ${_label(vTexts, vExpense)} (${money(vExpense.cents)})',
  ];
  final vBytes = await buildTextPdf(vTexts.yearWheelPdfTitle(pYear), vLines);
  await pSharer.shareBytes('jalon-budget-$pYear.pdf', vBytes, pMime: 'application/pdf');
}

String _label(AppLocalizations pTexts, BigExpense pExpense) {
  if (pExpense.installment) {
    return pTexts.yearBudgetInstallment;
  }
  final vUnit = pExpense.propertyTaxUnit;
  if (vUnit != null) {
    return pTexts.yearBudgetPropertyTax(vUnit);
  }

  return pExpense.item?.name ?? '';
}
