import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/statement.dart';
import '../logic/statement_categories.dart';
import '../logic/statement_insights.dart';
import 'statements_sections.dart';

/// « À retenir » : part des revenus gardée, poids des charges fixes, plus grosses dépenses du
/// dernier mois et paiements inhabituels.
List<Widget> statementsInsightsSection(
  BuildContext pContext,
  AppLocalizations pTexts, {
  required List<StatementLine> pLines,
  required Map<String, StatementCategory> pRules,
}) {
  final vInsights = buildStatementInsights(pLines, pOverrides: pRules);
  if (vInsights == null || vInsights.isEmpty) {
    return const [];
  }
  final vLocale = Localizations.localeOf(pContext);
  String money(int pCents) => formatMoney(pCents, pLanguage: vLocale.languageCode);
  final vMonth = DateFormat.yMMMM(vLocale.toString()).format(vInsights.month);
  final vDay = DateFormat.MMMd(vLocale.toString());

  return [
    const SizedBox(height: 16),
    Text(
      pTexts.insightsTitle(vMonth),
      key: const Key('insights-title'),
      style: Theme.of(pContext).textTheme.titleMedium,
    ),
    const SizedBox(height: 8),
    if (vInsights.keptPercent case final int vKept)
      Text(
        vInsights.averageKeptPercent == null
            ? pTexts.insightsKept(vKept)
            : pTexts.insightsKeptAverage(vKept, vInsights.averageKeptPercent!),
        key: const Key('insights-kept'),
      ),
    if (vInsights.fixedMonthlyCents > 0)
      Text(
        vInsights.fixedPercent == null
            ? pTexts.insightsFixed(money(vInsights.fixedMonthlyCents))
            : pTexts.insightsFixedShare(
                money(vInsights.fixedMonthlyCents),
                vInsights.fixedPercent!,
              ),
        key: const Key('insights-fixed'),
      ),
    if (vInsights.biggest.isNotEmpty) ...[
      const SizedBox(height: 8),
      Text(pTexts.insightsBiggest, style: Theme.of(pContext).textTheme.labelLarge),
      for (final vLine in vInsights.biggest)
        Text(
          pTexts.insightsLine(vDay.format(vLine.date), vLine.label, money(-vLine.cents)),
          key: Key('insights-biggest-${vLine.date.toIso8601String()}-${vLine.cents}'),
        ),
    ],
    if (vInsights.yearChanges.isNotEmpty) ...[
      const SizedBox(height: 8),
      Text(pTexts.insightsYear, style: Theme.of(pContext).textTheme.labelLarge),
      for (final vChange in vInsights.yearChanges)
        Text(
          pTexts.insightsYearLine(
            StatementsSections.categoryName(pTexts, vChange.category),
            money(vChange.nowCents),
            money(vChange.beforeCents),
          ),
          key: Key('insights-year-${vChange.category.name}'),
        ),
    ],
    if (vInsights.unusual.isNotEmpty) ...[
      const SizedBox(height: 8),
      Text(pTexts.insightsUnusual, style: Theme.of(pContext).textTheme.labelLarge),
      for (final vCharge in vInsights.unusual)
        Text(
          pTexts.insightsUnusualLine(
            vDay.format(vCharge.line.date),
            vCharge.line.label,
            money(vCharge.cents),
            money(vCharge.usualCents),
          ),
          key: Key('insights-unusual-${vCharge.line.date.toIso8601String()}-${vCharge.cents}'),
        ),
    ],
  ];
}
