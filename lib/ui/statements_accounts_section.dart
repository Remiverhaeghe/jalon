import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/statement_accounts.dart';
import 'figure_row.dart';

/// Une ligne par compte (dernier mois), quand les relevés lus en couvrent plusieurs.
List<Widget> statementsAccountsSection(
  BuildContext pContext,
  AppLocalizations pTexts, {
  required List<AccountSummary> pSummaries,
}) {
  if (pSummaries.length < 2) {
    return const [];
  }
  final vLocale = Localizations.localeOf(pContext);
  String money(int pCents) => formatMoney(pCents, pLanguage: vLocale.languageCode);
  final vMonth = DateFormat.yMMM(vLocale.toString());
  final vError = Theme.of(pContext).colorScheme.error;

  return [
    const SizedBox(height: 16),
    Text(
      pTexts.accountsTitle,
      key: const Key('accounts-title'),
      style: Theme.of(pContext).textTheme.titleMedium,
    ),
    const SizedBox(height: 8),
    for (final vSummary in pSummaries)
      FigureRow(
        key: Key('accounts-${vSummary.name}'),
        title:
            '${vSummary.name.isEmpty ? pTexts.accountsUnnamed : vSummary.name} · '
            '${vMonth.format(vSummary.month)}',
        figures: [
          Figure(label: pTexts.figIncome, value: money(vSummary.incomeCents)),
          Figure(label: pTexts.figSpent, value: money(vSummary.spentCents)),
          if (vSummary.keptPercent != null)
            Figure(label: pTexts.figKept, value: '${vSummary.keptPercent} %'),
          Figure(
            label: pTexts.figVariation,
            value: money(vSummary.periodNetCents),
            color: vSummary.periodNetCents < 0 ? vError : null,
          ),
        ],
      ),
  ];
}

/// Reste estimé en fin de mois, quand les relevés lus couvrent le mois en cours.
List<Widget> statementsForecastSection(
  BuildContext pContext,
  AppLocalizations pTexts, {
  required MonthForecast? pForecast,
}) {
  if (pForecast == null) {
    return const [];
  }
  final vLocale = Localizations.localeOf(pContext);
  String money(int pCents) => formatMoney(pCents, pLanguage: vLocale.languageCode);

  return [
    const SizedBox(height: 16),
    Text(
      pTexts.forecastTitle,
      key: const Key('forecast-title'),
      style: Theme.of(pContext).textTheme.titleMedium,
    ),
    const SizedBox(height: 8),
    FigureRow(
      key: const Key('forecast-body'),
      figures: [
        Figure(label: pTexts.figLeft, value: money(pForecast.projectedLeftCents)),
        Figure(
          label: pTexts.figPerDay,
          value: money(pForecast.perDayCents),
          color: pForecast.perDayCents < 0 ? Theme.of(pContext).colorScheme.error : null,
        ),
        Figure(
          label: pTexts.figPerWeek,
          value: money(pForecast.perDayCents * 7),
          color: pForecast.perDayCents < 0 ? Theme.of(pContext).colorScheme.error : null,
        ),
        Figure(
          label: pTexts.figUpcoming,
          value: '${money(pForecast.upcomingCents)} · ${pForecast.upcomingCount}',
        ),
      ],
    ),
  ];
}

/// Estimation de l'année au rythme des mois lus ; rien sans deux mois complets.
List<Widget> statementsYearSection(
  BuildContext pContext,
  AppLocalizations pTexts, {
  required YearForecast? pForecast,
}) {
  if (pForecast == null) {
    return const [];
  }
  final vLocale = Localizations.localeOf(pContext);
  String money(int pCents) => formatMoney(pCents, pLanguage: vLocale.languageCode);

  return [
    const SizedBox(height: 16),
    Text(
      pTexts.yearForecastTitle,
      key: const Key('year-forecast-title'),
      style: Theme.of(pContext).textTheme.titleMedium,
    ),
    const SizedBox(height: 8),
    FigureRow(
      key: const Key('year-forecast-body'),
      figures: [
        Figure(label: pTexts.figMonthsRead, value: '${pForecast.monthsRead}'),
        Figure(label: pTexts.figSpent, value: money(pForecast.projectedSpentCents)),
        Figure(label: pTexts.figIncome, value: money(pForecast.projectedIncomeCents)),
        Figure(label: pTexts.figLeft, value: money(pForecast.projectedLeftCents)),
      ],
    ),
  ];
}
