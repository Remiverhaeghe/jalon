import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/statement_accounts.dart';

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

  return [
    const SizedBox(height: 16),
    Text(
      pTexts.accountsTitle,
      key: const Key('accounts-title'),
      style: Theme.of(pContext).textTheme.titleMedium,
    ),
    const SizedBox(height: 8),
    for (final vSummary in pSummaries)
      Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          vSummary.keptPercent == null
              ? pTexts.accountsLine(
                  vSummary.name.isEmpty ? pTexts.accountsUnnamed : vSummary.name,
                  vMonth.format(vSummary.month),
                  money(vSummary.incomeCents),
                  money(vSummary.spentCents),
                )
              : pTexts.accountsLineKept(
                  vSummary.name.isEmpty ? pTexts.accountsUnnamed : vSummary.name,
                  vMonth.format(vSummary.month),
                  money(vSummary.incomeCents),
                  money(vSummary.spentCents),
                  vSummary.keptPercent!,
                ),
          key: Key('accounts-${vSummary.name}'),
        ),
      ),
    for (final vSummary in pSummaries)
      Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text(
          pTexts.accountsNet(
            vSummary.name.isEmpty ? pTexts.accountsUnnamed : vSummary.name,
            money(vSummary.periodNetCents),
            vSummary.monthCount,
          ),
          key: Key('accounts-net-${vSummary.name}'),
        ),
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
    Text(
      pTexts.forecastBody(
        money(pForecast.projectedLeftCents),
        pForecast.daysLeft,
        money(pForecast.upcomingCents),
        pForecast.upcomingCount,
      ),
      key: const Key('forecast-body'),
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
    Text(
      pTexts.yearForecastBody(
        pForecast.monthsRead,
        money(pForecast.projectedSpentCents),
        money(pForecast.projectedIncomeCents),
        money(pForecast.projectedLeftCents),
      ),
      key: const Key('year-forecast-body'),
    ),
  ];
}
