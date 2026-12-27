import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/statement.dart';
import '../logic/statement_categories.dart';
import '../logic/tax_receipts.dart';
import '../logic/text_pdf.dart';
import '../logic/year_documents.dart';
import '../storage/file_sharer.dart';
import 'receipt_dialog.dart' show receiptKindLabel;
import 'statements_sections.dart';

/// Documents à partager tirés des relevés : le bilan de l'année, les pistes pour l'impôt et le
/// dossier de prêt (moyennes sans libellés). Chacun s'écrit en PDF et se partage par la feuille du
/// téléphone ; rien ne part sur Internet.
Widget statementsDocumentsSection(
  BuildContext pContext, {
  required List<StatementLine> pLines,
  required Map<String, StatementCategory> pRules,
  required FileSharer pSharer,
}) {
  if (pLines.isEmpty) {
    return const SizedBox.shrink();
  }
  final vTexts = AppLocalizations.of(pContext);
  final vLocale = Localizations.localeOf(pContext);
  final vNewest = pLines.map((pLine) => pLine.date).reduce((pA, pB) => pA.isAfter(pB) ? pA : pB);

  Future<void> share(String pName, String pTitle, List<String> pBody) async {
    final vBytes = await buildTextPdf(pTitle, pBody);
    await pSharer.shareBytes(pName, vBytes, pMime: 'application/pdf');
  }

  return Padding(
    padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(vTexts.docTitle, style: Theme.of(pContext).textTheme.titleSmall),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton(
              key: const Key('doc-year'),
              onPressed: () => share(
                'jalon-bilan-${vNewest.year}.pdf',
                vTexts.docYearTitle(vNewest.year),
                yearReportLines(vTexts, vLocale, pLines, vNewest.year, pRules),
              ),
              child: Text(vTexts.docYear),
            ),
            OutlinedButton(
              key: const Key('doc-tax'),
              onPressed: () => share(
                'jalon-impots-${vNewest.year}.pdf',
                vTexts.docTaxTitle(vNewest.year),
                taxLines(vTexts, vLocale, pLines, vNewest.year),
              ),
              child: Text(vTexts.docTax),
            ),
            OutlinedButton(
              key: const Key('doc-loan'),
              onPressed: () => share(
                'jalon-dossier-pret.pdf',
                vTexts.docLoanTitle,
                loanLines(vTexts, vLocale, pLines, pRules),
              ),
              child: Text(vTexts.docLoan),
            ),
          ],
        ),
      ],
    ),
  );
}

/// Les lignes du PDF du bilan de [pYear] ; une seule ligne d'absence quand l'année est vide.
List<String> yearReportLines(
  AppLocalizations pTexts,
  Locale pLocale,
  List<StatementLine> pLines,
  int pYear,
  Map<String, StatementCategory> pRules,
) {
  String money(int pCents) => formatMoney(pCents, pLanguage: pLocale.languageCode);
  final vReport = yearReport(pLines, pYear, pOverrides: pRules);
  if (vReport == null) {
    return [pTexts.docEmpty];
  }

  return [
    '${pTexts.figMonthsRead} : ${vReport.months}',
    '${pTexts.figIncome} : ${money(vReport.incomeCents)}',
    '${pTexts.figSpent} : ${money(vReport.spentCents)}',
    '${pTexts.figLeft} : ${money(vReport.leftCents)}',
    '${pTexts.figSaved} : ${money(vReport.savedCents)}',
    '',
    '# ${pTexts.flowTitle}',
    for (final (vCategory, vCents) in vReport.families)
      '${StatementsSections.categoryName(pTexts, vCategory)} : ${money(vCents)}',
    '',
    '# ${pTexts.yearlyTitle}',
    '${pTexts.yearlyCount} : ${vReport.recurringCount}',
    '${pTexts.yearlyTotal} : ${money(vReport.recurringYearlyCents)}',
  ];
}

/// Les lignes du PDF des pistes pour l'impôt de [pYear] : par famille, les opérations puis le total
/// et la case de la déclaration.
List<String> taxLines(
  AppLocalizations pTexts,
  Locale pLocale,
  List<StatementLine> pLines,
  int pYear,
) {
  String money(int pCents) => formatMoney(pCents, pLanguage: pLocale.languageCode);
  final vDay = DateFormat.yMd(pLocale.toString());
  final vFound = taxCandidates(pLines, pYear);
  if (vFound.isEmpty) {
    return [pTexts.docTaxNone, '', pTexts.docTaxNote];
  }

  return [
    pTexts.docTaxNote,
    for (final vKind in ReceiptKind.values)
      if (vFound.any((pOne) => pOne.kind == vKind)) ...[
        '',
        '# ${receiptKindLabel(pTexts, vKind)} (${vKind.box})',
        for (final vOne in vFound)
          if (vOne.kind == vKind)
            '${vDay.format(vOne.line.date)} : ${vOne.line.label} (${money(-vOne.line.cents)})',
        '${pTexts.docTotal} : ${money(taxTotalCents(vFound, vKind))}',
      ],
  ];
}

/// Les lignes du PDF du dossier de prêt : des moyennes mensuelles, jamais un libellé d'opération.
List<String> loanLines(
  AppLocalizations pTexts,
  Locale pLocale,
  List<StatementLine> pLines,
  Map<String, StatementCategory> pRules,
) {
  String money(int pCents) => formatMoney(pCents, pLanguage: pLocale.languageCode);
  final vFile = loanFile(pLines, pOverrides: pRules);
  if (vFile == null) {
    return [pTexts.docEmpty];
  }

  return [
    pTexts.docLoanNote(vFile.months),
    '',
    '${pTexts.figIncome} : ${money(vFile.incomeCents)}',
    '${pTexts.figSpent} : ${money(vFile.spentCents)}',
    '${pTexts.figFixed} : ${money(vFile.fixedCents)}',
    if (vFile.fixedPercent != null) '${pTexts.figShare} : ${vFile.fixedPercent} %',
    '${pTexts.figSaved} : ${money(vFile.savedCents)}',
  ];
}
