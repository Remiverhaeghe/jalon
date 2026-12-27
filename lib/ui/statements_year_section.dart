import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/annual_balance.dart';
import '../logic/money.dart';
import '../logic/statement.dart';
import '../logic/statement_categories.dart';
import 'figure_row.dart';

/// Bilan de l'année lue : entrées, sorties et épargne, avec l'écart des sorties face aux mêmes mois
/// de l'an dernier. Absent quand l'année compte moins de trois mois lus.
List<Widget> statementsYearSection(
  BuildContext pContext,
  AppLocalizations pTexts, {
  required List<StatementLine> pLines,
  required Map<String, StatementCategory> pRules,
}) {
  final vBalance = annualBalance(pLines, pOverrides: pRules);
  if (vBalance == null) {
    return const [];
  }
  final vLanguage = Localizations.localeOf(pContext).languageCode;
  String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);
  final vChange = vBalance.spentChangePercent;
  final vError = Theme.of(pContext).colorScheme.error;

  return [
    const SizedBox(height: 16),
    FigureRow(
      key: const Key('year-balance'),
      title: pTexts.yearBalanceTitle(vBalance.year, vBalance.months),
      figures: [
        Figure(label: pTexts.figIncome, value: money(vBalance.incomeCents)),
        Figure(label: pTexts.figSpent, value: money(vBalance.spentCents)),
        Figure(
          label: pTexts.yearBalanceSaved,
          value: money(vBalance.savedCents),
        ),
      ],
    ),
    if (vChange != null)
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(
          vChange > 0
              ? pTexts.yearBalanceUp(vChange)
              : vChange < 0
              ? pTexts.yearBalanceDown(-vChange)
              : pTexts.yearBalanceSame,
          key: const Key('year-balance-change'),
          style: TextStyle(color: vChange > 0 ? vError : null),
        ),
      ),
  ];
}
