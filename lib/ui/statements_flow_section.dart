import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/cash_flow.dart';
import 'cash_flow_bars.dart';

/// Barres entrées et sorties des derniers mois ; rien sous deux mois lus.
List<Widget> statementsFlowSection(
  BuildContext pContext,
  AppLocalizations pTexts, {
  required List<CashFlowMonth> pMonths,
}) {
  if (pMonths.length < 2) {
    return const [];
  }

  return [
    const SizedBox(height: 16),
    Text(
      pTexts.cashFlowTitle,
      key: const Key('cash-flow-title'),
      style: Theme.of(pContext).textTheme.titleMedium,
    ),
    const SizedBox(height: 8),
    CashFlowBars(months: pMonths),
  ];
}
