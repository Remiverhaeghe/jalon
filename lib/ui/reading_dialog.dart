import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/invoice_reader.dart';
import '../logic/money.dart';
import '../logic/paper_reader.dart';
import '../logic/papers.dart';
import '../logic/reading_summary.dart';
import 'paper_text.dart';

String _label(AppLocalizations pTexts, ReadingField pField) => switch (pField) {
    ReadingField.person => pTexts.readFieldPerson,
    ReadingField.payslipGross => pTexts.readFieldPayslipGross,
    ReadingField.payslipNet => pTexts.readFieldPayslipNet,
    ReadingField.payslipTaxable => pTexts.readFieldPayslipTaxable,
    ReadingField.payslipBonus => pTexts.readFieldPayslipBonus,
    ReadingField.payslipProfitShare => pTexts.readFieldPayslipProfitShare,
    ReadingField.jobEmployer => pTexts.readFieldJobEmployer,
    ReadingField.jobTitle => pTexts.readFieldJobTitle,
    ReadingField.jobCoefficient => pTexts.readFieldJobCoefficient,
    ReadingField.jobConvention => pTexts.readFieldJobConvention,
    ReadingField.jobEntered => pTexts.readFieldJobEntered,
    ReadingField.contractType => pTexts.readFieldContractType,
    ReadingField.contractTrial => pTexts.readFieldContractTrial,
    ReadingField.contractNotice => pTexts.readFieldContractNotice,
    ReadingField.contractSalary => pTexts.readFieldContractSalary,
    ReadingField.contractHours => pTexts.readFieldContractHours,
    ReadingField.taxIncome => pTexts.readFieldTaxIncome,
    ReadingField.taxAmount => pTexts.readFieldTaxAmount,
    ReadingField.settlement => pTexts.readFieldSettlement,
    ReadingField.identityExpires => pTexts.readFieldIdentityExpires,
    ReadingField.invoiceVendor => pTexts.readFieldInvoiceVendor,
    ReadingField.invoiceAmount => pTexts.readFieldInvoiceAmount,
    ReadingField.invoiceDate => pTexts.readFieldInvoiceDate,
    ReadingField.rentRent => pTexts.readFieldRentRent,
    ReadingField.rentCharges => pTexts.readFieldRentCharges,
    ReadingField.pensionMonthly => pTexts.readFieldPensionMonthly,
    ReadingField.pensionDepart => pTexts.readFieldPensionDepart,
    ReadingField.chequeAmount => pTexts.readFieldChequeAmount,
    ReadingField.chequeDeadline => pTexts.readFieldChequeDeadline,
    ReadingField.holdingValue => pTexts.readFieldHoldingValue,
    ReadingField.lifeInvested => pTexts.readFieldLifeInvested,
    ReadingField.propertyTax => pTexts.readFieldPropertyTax,
    ReadingField.loanPrincipal => pTexts.readFieldLoanPrincipal,
    ReadingField.loanMonthly => pTexts.readFieldLoanMonthly,
    ReadingField.homeInsurance => pTexts.readFieldHomeInsurance,
    ReadingField.statementDebits => pTexts.readFieldStatementDebits,
};

IconData _icon(ReadingField pField) => switch (pField) {
  ReadingField.person => Icons.person_outline,
  ReadingField.payslipGross ||
  ReadingField.payslipNet ||
  ReadingField.payslipTaxable ||
  ReadingField.contractSalary ||
  ReadingField.pensionMonthly => Icons.payments_outlined,
  ReadingField.payslipBonus || ReadingField.payslipProfitShare => Icons.savings_outlined,
  ReadingField.jobEmployer || ReadingField.jobTitle => Icons.work_outline,
  ReadingField.jobCoefficient || ReadingField.jobConvention => Icons.gavel_outlined,
  ReadingField.jobEntered ||
  ReadingField.invoiceDate ||
  ReadingField.chequeDeadline ||
  ReadingField.identityExpires => Icons.event_outlined,
  ReadingField.contractType ||
  ReadingField.contractTrial ||
  ReadingField.contractNotice ||
  ReadingField.contractHours => Icons.assignment_outlined,
  ReadingField.taxIncome || ReadingField.taxAmount || ReadingField.settlement => Icons.receipt_long_outlined,
  ReadingField.rentRent || ReadingField.rentCharges => Icons.home_outlined,
  ReadingField.holdingValue || ReadingField.lifeInvested => Icons.trending_up,
  ReadingField.loanPrincipal || ReadingField.loanMonthly => Icons.account_balance_outlined,
  _ => Icons.label_outline,
};

String _value(ReadingFinding pOne, String pLanguage) =>
    pOne.text ??
    (pOne.cents != null
        ? formatMoney(pOne.cents!, pLanguage: pLanguage)
        : (pOne.date != null
              ? DateFormat.yMMMd(pLanguage).format(pOne.date!)
              : '${pOne.number}'));

/// Ce qu'une lecture a trouvé sur [pPaper] : sorte, mois, dossier, puis une pastille par valeur lue
/// et un voyant de fiabilité.
Future<void> showReadingDialog(
  BuildContext pContext, {
  required Paper pPaper,
  required PaperReading pReading,
  required InvoiceGuess pGuess,
  required String pFolderName,
}) {
  final vTexts = AppLocalizations.of(pContext);
  final vLanguage = Localizations.localeOf(pContext).toString();
  final vFindings = readingFindings(pReading, pGuess);
  final vReliability = readingReliability(pReading, vFindings);
  final (vColor, vWord) = switch (vReliability) {
    Reliability.sure => (Colors.green, vTexts.readSure),
    Reliability.partial => (Colors.orange, vTexts.readPartial),
    Reliability.none => (Colors.red, vTexts.readNone),
  };

  return showDialog<void>(
    context: pContext,
    builder: (pDialog) => AlertDialog(
      title: Row(
        children: [
          Icon(Icons.circle, size: 14, color: vColor, key: const Key('read-light')),
          const SizedBox(width: 8),
          Expanded(child: Text(vTexts.invoiceTitle)),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(vWord),
            if (pReading.kind case final PaperKind vKind)
              Text(vTexts.paperReadKind(paperKindLabel(vTexts, vKind))),
            if (pReading.period case final DateTime vPeriod)
              Text(
                vTexts.paperReadMonth(
                  periodText(vLanguage, vPeriod, pReading.kind?.cadence ?? PaperCadence.monthly),
                ),
              ),
            if (pFolderName.isNotEmpty) Text(vTexts.paperReadFolder(pFolderName)),
            if (vFindings.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final vOne in vFindings)
                    Chip(
                      key: Key('read-${vOne.field.name}'),
                      avatar: Icon(_icon(vOne.field), size: 16),
                      label: Text('${_label(vTexts, vOne.field)} : ${_value(vOne, vLanguage)}'),
                    ),
                ],
              ),
            ],
            if (pReading.kind != null && pReading.kind != pPaper.kind) ...[
              const SizedBox(height: 8),
              Text(
                vTexts.paperReadDiffers(
                  paperKindLabel(vTexts, pPaper.kind),
                  paperKindLabel(vTexts, pReading.kind!),
                ),
                key: const Key('paper-read-differs'),
              ),
            ],
          ],
        ),
      ),
      actions: [
        FilledButton(
          key: const Key('paper-read-close'),
          onPressed: () => Navigator.pop(pDialog),
          child: Text(vTexts.papersClose),
        ),
      ],
    ),
  );
}
