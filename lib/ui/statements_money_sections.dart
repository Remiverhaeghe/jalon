import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/quarterly.dart';
import '../logic/statement.dart';
import '../logic/statement_categories.dart';
import '../logic/statement_money.dart';
import '../state/settings_controller.dart';
import '../storage/text_clipboard.dart';
import 'savings_screen.dart';
import 'expandable_text.dart';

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
  final vTitle = Theme.of(pContext).textTheme.titleMedium;
  final vSmall = Theme.of(pContext).textTheme.bodySmall;
  final vTable = monthlyTable(pLines, pOverrides: pRules);
  final vChanges = amountChanges(pLines, pOverrides: pRules);
  final vYear = billsYearOverYear(pLines, pOverrides: pRules);
  final vProposal = proposeSavings(pLines, pOverrides: pRules);
  final vQuarter = quarterSummary(pLines, pNow, pOverrides: pRules);

  return [
    const SizedBox(height: 16),
    Text(pTexts.monthTableTitle, style: vTitle),
    for (final vRow in vTable)
      Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(
          pTexts.monthTableRow(
            vMonthName.format(vRow.month),
            money(vRow.incomeCents),
            money(vRow.spentCents),
            money(vRow.leftCents),
          ),
          key: Key('month-row-${vRow.month.toIso8601String()}'),
        ),
      ),
    if (vChanges.isNotEmpty) ...[
      const SizedBox(height: 16),
      Text(pTexts.amountChangeTitle, style: vTitle),
      for (final vChange in vChanges)
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            pTexts.amountChangeRow(
              vChange.label,
              money(vChange.beforeCents),
              money(vChange.nowCents),
              vDay.format(vChange.on),
            ),
            key: Key('amount-change-${vChange.label}'),
          ),
        ),
    ],
    if (vYear != null) ...[
      const SizedBox(height: 16),
      Text(pTexts.yearBillsTitle, style: vTitle),
      Text(
        pTexts.yearBillsRow(
          '${vMonthName.format(vYear.months.first)} – ${vMonthName.format(vYear.months.last)}',
          money(vYear.thisYearCents),
          money(vYear.lastYearCents),
        ),
        key: const Key('year-bills'),
      ),
    ],
    if (vProposal != null) ...[
      const SizedBox(height: 16),
      Text(pTexts.savingsProposalTitle, style: vTitle),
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
