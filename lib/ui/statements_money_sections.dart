import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/cash_flow.dart';
import '../logic/money.dart';
import '../logic/quarterly.dart';
import '../logic/statement.dart';
import '../logic/statement_categories.dart';
import '../logic/statement_money.dart';
import '../state/settings_controller.dart';
import '../storage/text_clipboard.dart';
import 'savings_screen.dart';
import 'expandable_text.dart';
import 'figure_row.dart';
import 'section_title.dart';

/// Le récapitulatif du trimestre en lignes à recopier sur le site de la Caf.
String quarterRecapText(AppLocalizations pTexts, String pLanguage, QuarterSummary pQuarter) {
  final vMonthName = DateFormat.yMMMM(pLanguage);
  String money(int pCents) => formatMoney(pCents, pLanguage: pLanguage);

  return [
    pTexts.quarterlyTitle,
    for (final vMonth in pQuarter.months)
      pTexts.quarterlyMonthRow(
        vMonthName.format(vMonth),
        money(pQuarter.incomeByMonth[vMonth] ?? 0),
      ),
    pTexts.quarterlyTotal(money(pQuarter.totalCents)),
    if (!pQuarter.complete)
      pTexts.quarterlyMissing(pQuarter.missing.map(vMonthName.format).join(', ')),
  ].join('\n');
}

/// Mois par mois, prélèvements qui changent, factures d'une année sur l'autre, ce qui peut être mis
/// de côté et objectifs d'épargne, sous les pistes de l'écran Relevés.
List<Widget> statementsMoneySections(
  BuildContext pContext,
  AppLocalizations pTexts, {
  required List<StatementLine> pLines,
  required Map<String, StatementCategory> pRules,
  required DateTime pNow,
  SettingsController? pSettings,
  TextClipboard pClipboard = const SystemClipboard(),
}) {
  final vLanguage = Localizations.localeOf(pContext).languageCode;
  final vMonthName = DateFormat.yMMMM(vLanguage);
  final vDay = DateFormat.yMd(vLanguage);
  String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);
  final vSmall = Theme.of(pContext).textTheme.bodySmall;
  final vTable = monthlyTable(pLines, pOverrides: pRules);
  final vChanges = amountChanges(pLines, pOverrides: pRules);
  final vYear = billsYearOverYear(pLines, pOverrides: pRules);
  final vProposal = proposeSavings(pLines, pOverrides: pRules);
  final vQuarter = quarterSummary(pLines, pNow, pOverrides: pRules);

  return [
    const SizedBox(height: 16),
    sectionTitle(pContext, Icons.calendar_view_month_outlined, pTexts.monthTableTitle),
    FigureTable(
      headers: [pTexts.figIncome, pTexts.figSpent, pTexts.figLeft],
      entries: [
        for (final vRow in vTable)
          (
            key: Key('month-row-${vRow.month.toIso8601String()}'),
            label: vMonthName.format(vRow.month),
            cells: [money(vRow.incomeCents), money(vRow.spentCents), money(vRow.leftCents)],
          ),
      ],
    ),
    if (vChanges.isNotEmpty) ...[
      const SizedBox(height: 16),
      sectionTitle(pContext, Icons.price_change_outlined, pTexts.amountChangeTitle),
      for (final vChange in vChanges)
        LineRow(
          key: Key('amount-change-${vChange.label}'),
          label: vChange.label,
          value: money(vChange.nowCents),
          hint: '${money(vChange.beforeCents)} → ${vDay.format(vChange.on)}',
        ),
    ],
    if (vYear != null) ...[
      const SizedBox(height: 16),
      sectionTitle(pContext, Icons.receipt_long_outlined, pTexts.yearBillsTitle),
      FigureRow(
        key: const Key('year-bills'),
        title: '${vMonthName.format(vYear.months.first)} – ${vMonthName.format(vYear.months.last)}',
        figures: [
          Figure(label: pTexts.figThisYear, value: money(vYear.thisYearCents)),
          Figure(label: pTexts.figBefore, value: money(vYear.lastYearCents)),
        ],
      ),
    ],
    if (vProposal != null) ...[
      const SizedBox(height: 16),
      sectionTitle(pContext, Icons.savings_outlined, pTexts.savingsProposalTitle),
      Text(
        vProposal.suggestedCents > 0
            ? pTexts.savingsProposalMonthly(
                money(vProposal.suggestedCents),
                money(vProposal.ruleCents),
                money(vProposal.marginCents),
              )
            : pTexts.savingsProposalNone,
        key: const Key('savings-proposal'),
      ),
      Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          pTexts.savingsProposalReserve(
            money(vProposal.reserveLowCents),
            money(vProposal.reserveHighCents),
          ),
          key: const Key('savings-reserve'),
        ),
      ),
      if (vProposal.monthsToLow case final int vMonths)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(pTexts.savingsProposalTime(vMonths)),
        ),
      Padding(
        padding: const EdgeInsets.only(top: 4),
        child: ExpandableText(pTexts.savingsProposalSources, style: vSmall),
      ),
    ],
    if (pSettings case final SettingsController vSettings) ...[
      const SizedBox(height: 8),
      OutlinedButton(
        key: const Key('savings-open'),
        onPressed: () => Navigator.of(pContext).push(
          MaterialPageRoute<void>(
            builder: (_) => SavingsScreen(
              settings: vSettings,
              now: pNow,
              suggestedCents: vProposal?.suggestedCents ?? 0,
              detectedCents: averageSavedCents(cashFlow(pLines, pOverrides: pRules)),
              flow: cashFlow(pLines, pOverrides: pRules),
            ),
          ),
        ),
        child: Text(pTexts.savingsOpen),
      ),
    ],
    const SizedBox(height: 8),
    OutlinedButton(
      key: const Key('quarterly-copy'),
      onPressed: () async {
        final vMessenger = ScaffoldMessenger.of(pContext);
        await pClipboard.write(quarterRecapText(pTexts, vLanguage, vQuarter));
        vMessenger.showSnackBar(SnackBar(content: Text(pTexts.quarterlyCopied)));
      },
      child: Text(pTexts.quarterlyCopy),
    ),
  ];
}
