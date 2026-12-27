import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/family_trend.dart';
import '../logic/money.dart';
import '../logic/income_forecast.dart';
import '../logic/overdraft.dart';
import '../logic/statement.dart';
import '../logic/statement_categories.dart';
import '../logic/statement_recurring.dart';
import '../state/settings_controller.dart';
import 'figure_row.dart';
import 'statements_sections.dart';

/// Chaque famille du dernier mois face à la moyenne des mois d'avant : un tableau, une flèche et un
/// écart en pour cent ; rien sans un mois d'avant.
List<Widget> statementsFamilyTrendSection(
  BuildContext pContext,
  AppLocalizations pTexts, {
  required List<StatementLine> pLines,
  required Map<String, StatementCategory> pRules,
}) {
  final vTrends = familyTrends(pLines, pOverrides: pRules);
  if (vTrends.isEmpty) {
    return const [];
  }
  final vLanguage = Localizations.localeOf(pContext).languageCode;
  String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);
  String arrow(FamilyTrend pTrend) {
    final vPercent = pTrend.percent;
    if (vPercent == null) {
      return 'new';
    }

    return vPercent > 0
        ? '↑ +$vPercent %'
        : vPercent < 0
        ? '↓ $vPercent %'
        : '= 0 %';
  }

  return [
    const SizedBox(height: 16),
    Text(
      pTexts.trendTitle,
      key: const Key('trend-title'),
      style: Theme.of(pContext).textTheme.titleMedium,
    ),
    const SizedBox(height: 8),
    FigureTable(
      headers: [pTexts.trendNow, pTexts.trendAverage, pTexts.trendGap],
      entries: [
        for (final vTrend in vTrends.take(8))
          (
            key: Key('trend-${vTrend.category.name}'),
            label: StatementsSections.categoryName(pTexts, vTrend.category),
            cells: [
              money(vTrend.nowCents),
              money(vTrend.averageCents),
              vTrend.percent == null ? pTexts.trendNew : arrow(vTrend),
            ],
          ),
      ],
    ),
  ];
}

/// Découvert à venir : le solde saisi, le plus bas atteint d'ici la fin du mois et le virement
/// conseillé. Sans solde saisi, un bouton pour le donner.
Widget statementsOverdraftSection({
  required SettingsController? pSettings,
  required List<DetectedSubscription> pUpcoming,
  required bool pMonthOpen,
  List<ExpectedIncome> pIncomes = const [],
}) {
  if (pSettings == null || !pMonthOpen) {
    return const SizedBox.shrink();
  }

  return ListenableBuilder(
    listenable: pSettings,
    builder: (pContext, _) {
      final vTexts = AppLocalizations.of(pContext);
      final vLanguage = Localizations.localeOf(pContext).languageCode;
      String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);
      final vBalance = pSettings.accountBalanceCents;
      final vError = Theme.of(pContext).colorScheme.error;

      Future<void> ask() async {
        final vText = await showDialog<String>(
          context: pContext,
          builder: (pDialog) =>
              _BalanceDialog(initial: vBalance == null ? '' : (vBalance / 100).toStringAsFixed(2)),
        );
        final vCents = vText == null ? null : parseSignedCents(vText);
        if (vCents != null) {
          await pSettings.setAccountBalance(vCents);
        }
      }

      if (vBalance == null) {
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: OutlinedButton.icon(
            key: const Key('overdraft-open'),
            onPressed: ask,
            icon: const Icon(Icons.account_balance_wallet_outlined),
            label: Text(vTexts.overdraftAsk),
          ),
        );
      }
      final vForecast = overdraftForecast(vBalance, pUpcoming, pIncomes: pIncomes);
      final vDay = DateFormat.MMMd(Localizations.localeOf(pContext).toString());

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FigureRow(
            key: const Key('overdraft-body'),
            title: vForecast.overdrawn
                ? vTexts.overdraftWarn(vDay.format(vForecast.firstNegative!))
                : vTexts.overdraftOk,
            figures: [
              Figure(label: vTexts.overdraftBalance, value: money(vBalance)),
              if (pIncomes.isNotEmpty)
                Figure(
                  label: vTexts.overdraftIncoming,
                  value: money(pIncomes.fold(0, (pSum, pOne) => pSum + pOne.income.cents)),
                ),
              Figure(
                label: vTexts.overdraftLowest,
                value: money(vForecast.lowestCents),
                color: vForecast.lowestCents < 0 ? vError : null,
              ),
              if (vForecast.adviceCents > 0)
                Figure(
                  label: vTexts.overdraftAdvice,
                  value: money(vForecast.adviceCents),
                  color: vError,
                ),
            ],
          ),
          TextButton(
            key: const Key('overdraft-edit'),
            onPressed: ask,
            child: Text(vTexts.overdraftEdit),
          ),
        ],
      );
    },
  );
}

/// Les paiements qui reviennent, par an : le total, le nombre, ceux dont le prix a monté, puis les
/// cinq plus coûteux ; rien sans paiement repéré.
List<Widget> statementsYearlySection(
  BuildContext pContext,
  AppLocalizations pTexts, {
  required List<DetectedSubscription> pFound,
}) {
  if (pFound.isEmpty) {
    return const [];
  }
  final vLanguage = Localizations.localeOf(pContext).languageCode;
  String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);
  final vRisen = [
    for (final vFound in pFound)
      if (vFound.previousCents != null && vFound.cents > vFound.previousCents!) vFound,
  ];

  return [
    FigureRow(
      key: const Key('yearly-body'),
      title: pTexts.yearlyTitle,
      figures: [
        Figure(label: pTexts.yearlyTotal, value: money(subscriptionsYearlyCents(pFound))),
        Figure(label: pTexts.yearlyCount, value: '${pFound.length}'),
        if (vRisen.isNotEmpty)
          Figure(
            label: pTexts.yearlyRisen,
            value: '${vRisen.length}',
            color: Theme.of(pContext).colorScheme.error,
          ),
      ],
    ),
    FigureTable(
      headers: [pTexts.yearlyPerYear],
      entries: [
        for (final vFound in pFound.take(5))
          (
            key: Key('yearly-${vFound.id}'),
            label: vFound.previousCents != null && vFound.cents > vFound.previousCents!
                ? '↑ ${vFound.label}'
                : vFound.label,
            cells: [money(vFound.yearlyCents)],
          ),
      ],
    ),
    const SizedBox(height: 8),
  ];
}

/// Boîte de saisie du solde : son champ vit et se libère avec elle.
class _BalanceDialog extends StatefulWidget {
  const _BalanceDialog({required this.initial});

  final String initial;

  @override
  State<_BalanceDialog> createState() => _BalanceDialogState();
}

class _BalanceDialogState extends State<_BalanceDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      title: Text(vTexts.overdraftAsk),
      content: TextField(
        key: const Key('overdraft-field'),
        controller: _controller,
        keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
        decoration: InputDecoration(labelText: vTexts.overdraftBalance),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(pContext).pop(), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('overdraft-save'),
          onPressed: () => Navigator.of(pContext).pop(_controller.text),
          child: Text(vTexts.save),
        ),
      ],
    );
  }
}
