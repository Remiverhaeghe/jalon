import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/cash_flow.dart';
import '../logic/money.dart';
import '../logic/savings.dart';
import '../logic/savings_pace.dart';
import 'figure_row.dart';

Color _lightColor(BuildContext pContext, SavingsLight pLight) => switch (pLight) {
  SavingsLight.good => Colors.green.shade400,
  SavingsLight.watch => Colors.amber.shade600,
  SavingsLight.bad => Theme.of(pContext).colorScheme.error,
};

/// Épargne au rythme réel : un feu par mois face au prévu (six derniers mois lus), ce que le
/// rythme réel donne dans douze mois et, par objectif, le mois où il sera atteint.
List<Widget> savingsPaceSection(
  BuildContext pContext, {
  required List<CashFlowMonth> pFlow,
  required List<SavingsGoal> pGoals,
  required DateTime pNow,
}) {
  if (pFlow.isEmpty) {
    return const [];
  }
  final vTexts = AppLocalizations.of(pContext);
  final vLocale = Localizations.localeOf(pContext);
  String money(int pCents) => formatMoney(pCents, pLanguage: vLocale.languageCode);
  final vMonthShort = DateFormat.MMM(vLocale.toString());
  final vMonthLong = DateFormat.yMMMM(vLocale.toString());
  final vPlanned = pGoals.fold(0, (pSum, pGoal) => pSum + pGoal.monthlyCents);
  final vPace = averageSavedCents(pFlow);
  final vLast = pFlow.length > 6 ? pFlow.sublist(pFlow.length - 6) : pFlow;
  final vSaved = pGoals.fold(0, (pSum, pGoal) => pSum + effectiveSavedCents(pGoal, pFlow));

  return [
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        key: const Key('savings-lights'),
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (final vMonth in vLast)
            Column(
              children: [
                Icon(
                  Icons.circle,
                  key: Key('savings-light-${vMonth.month.month}'),
                  color: _lightColor(pContext, savingsLight(vMonth.savedCents, vPlanned)),
                ),
                Text(vMonthShort.format(vMonth.month)),
                Text(money(vMonth.savedCents), style: Theme.of(pContext).textTheme.bodySmall),
              ],
            ),
        ],
      ),
    ),
    if (vPace > 0)
      FigureRow(
        key: const Key('savings-pace'),
        title: vTexts.savingsPaceTitle,
        figures: [
          Figure(label: vTexts.savingsPaceReal, value: money(vPace)),
          Figure(
            label: vTexts.savingsPaceIn12,
            value: money(projectedCents(vSaved, vPace, 12)),
          ),
        ],
      ),
    for (final vGoal in pGoals)
      if (!vGoal.reached && reachMonthAtPace(withDetected(vGoal, pFlow), vPace, pNow) != null)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          child: Text(
            vTexts.savingsPaceReach(
              vGoal.name,
              vMonthLong.format(reachMonthAtPace(withDetected(vGoal, pFlow), vPace, pNow)!),
            ),
            key: Key('savings-pace-${vGoal.id}'),
          ),
        ),
  ];
}
