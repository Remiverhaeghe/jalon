import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/statement.dart';
import '../logic/statement_categories.dart';
import '../logic/statement_insights.dart';
import 'figure_row.dart';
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
      FigureRow(
        key: const Key('insights-kept'),
        figures: [
          Figure(label: pTexts.figKept, value: '$vKept %'),
          if (vInsights.averageKeptPercent case final int vAverage)
            Figure(label: pTexts.figAverage, value: '$vAverage %'),
        ],
      ),
    if (vInsights.fixedMonthlyCents > 0)
      FigureRow(
        key: const Key('insights-fixed'),
        figures: [
          Figure(label: pTexts.figFixed, value: money(vInsights.fixedMonthlyCents)),
          if (vInsights.fixedPercent case final int vShare)
            Figure(label: pTexts.figShare, value: '$vShare %'),
        ],
      ),
    if (vInsights.biggest.isNotEmpty) ...[
      const SizedBox(height: 8),
      Text(pTexts.insightsBiggest, style: Theme.of(pContext).textTheme.labelLarge),
      for (final vLine in vInsights.biggest)
        LineRow(
          key: Key('insights-biggest-${vLine.date.toIso8601String()}-${vLine.cents}'),
          label: vLine.label,
          value: money(-vLine.cents),
          hint: vDay.format(vLine.date),
        ),
    ],
    if (vInsights.yearChanges.isNotEmpty) ...[
      const SizedBox(height: 8),
      Text(pTexts.insightsYear, style: Theme.of(pContext).textTheme.labelLarge),
      for (final vChange in vInsights.yearChanges)
        LineRow(
          key: Key('insights-year-${vChange.category.name}'),
          label: StatementsSections.categoryName(pTexts, vChange.category),
          value: money(vChange.nowCents),
          hint: pTexts.figLastYear(money(vChange.beforeCents)),
        ),
    ],
    if (vInsights.unusual.isNotEmpty) ...[
      const SizedBox(height: 8),
      Text(pTexts.insightsUnusual, style: Theme.of(pContext).textTheme.labelLarge),
      for (final vCharge in vInsights.unusual)
        LineRow(
          key: Key('insights-unusual-${vCharge.line.date.toIso8601String()}-${vCharge.cents}'),
          label: '${vDay.format(vCharge.line.date)} · ${vCharge.line.label}',
          value: money(vCharge.cents),
          hint: pTexts.figUsual(money(vCharge.usualCents)),
        ),
    ],
  ];
}
