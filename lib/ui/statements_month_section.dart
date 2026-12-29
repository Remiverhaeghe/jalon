import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/month_insights.dart';
import '../logic/statement.dart';
import '../logic/statement_categories.dart';
import 'figure_row.dart';
import 'statements_sections.dart';
import 'section_title.dart';

/// Regards sur le dernier mois : face au mois type (et ce qui le fait monter), face au même mois de
/// l'an dernier, et les familles qui ont leur saison. Chaque bloc se tait quand les relevés ne
/// suffisent pas.
List<Widget> statementsMonthSection(
  BuildContext pContext,
  AppLocalizations pTexts, {
  required List<StatementLine> pLines,
  required Map<String, StatementCategory> pRules,
}) {
  final vLocale = Localizations.localeOf(pContext);
  String money(int pCents) => formatMoney(pCents, pLanguage: vLocale.languageCode);
  final vError = Theme.of(pContext).colorScheme.error;
  final vTypical = typicalMonth(pLines, pOverrides: pRules);
  final vTippers = monthTippers(pLines, pOverrides: pRules);
  final vYearAgo = yearAgoComparison(pLines, pOverrides: pRules);
  final vSeasons = seasonalPeaks(pLines, pOverrides: pRules);
  final vMonthName = DateFormat.MMMM(vLocale.toString());

  return [
    if (vTypical != null) ...[
      const SizedBox(height: 16),
      FigureRow(
        key: const Key('month-typical'),
        title: pTexts.monthTypicalTitle,
        figures: [
          Figure(label: pTexts.monthTypicalUsual, value: money(vTypical.typicalCents)),
          Figure(
            label: pTexts.monthTypicalNow,
            value: money(vTypical.lastCents),
            color: vTypical.unusual ? vError : null,
          ),
          if (vTypical.percent != null)
            Figure(
              label: pTexts.trendGap,
              value: '${vTypical.percent! > 0 ? '+' : ''}${vTypical.percent} %',
              color: vTypical.unusual ? vError : null,
            ),
        ],
      ),
      if (vTippers.isNotEmpty) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
          child: Text(pTexts.monthTippersTitle, style: Theme.of(pContext).textTheme.bodySmall),
        ),
        for (final vLine in vTippers)
          LineRow(
            key: Key('month-tipper-${vTippers.indexOf(vLine)}'),
            label: vLine.label,
            value: money(-vLine.cents),
          ),
      ],
    ],
    if (vYearAgo.isNotEmpty) ...[
      const SizedBox(height: 16),
      sectionTitle(pContext, Icons.history_toggle_off, pTexts.yearAgoTitle),
      const SizedBox(height: 8),
      FigureTable(
        headers: [pTexts.monthTypicalNow, pTexts.yearAgoBefore, pTexts.trendGap],
        entries: [
          for (final vOne in vYearAgo.take(8))
            (
              key: Key('year-ago-${vOne.category.name}'),
              label: StatementsSections.categoryName(pTexts, vOne.category),
              cells: [
                money(vOne.nowCents),
                money(vOne.beforeCents),
                vOne.percent == null
                    ? pTexts.trendNew
                    : '${vOne.percent! > 0
                          ? '↑ +'
                          : vOne.percent! < 0
                          ? '↓ '
                          : '= '}${vOne.percent} %',
              ],
            ),
        ],
      ),
    ],
    if (vSeasons.isNotEmpty) ...[
      const SizedBox(height: 16),
      sectionTitle(pContext, Icons.wb_sunny_outlined, pTexts.seasonTitle),
      for (final vPeak in vSeasons)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          child: Text(
            pTexts.seasonPeak(
              StatementsSections.categoryName(pTexts, vPeak.category),
              vMonthName.format(DateTime(2000, vPeak.month)),
              vPeak.timesAverage,
            ),
            key: Key('season-${vPeak.category.name}'),
          ),
        ),
    ],
  ];
}
