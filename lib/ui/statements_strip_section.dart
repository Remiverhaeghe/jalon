import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/cash_flow.dart';
import '../logic/month_lights.dart';

Color _color(BuildContext pContext, MonthLight? pLight) => switch (pLight) {
  MonthLight.good => Colors.green.shade400,
  MonthLight.watch => Colors.amber.shade600,
  MonthLight.bad => Theme.of(pContext).colorScheme.error,
  null => Theme.of(pContext).disabledColor,
};

/// La frise des mois lus : une pastille par mois (verte, orange ou rouge) avec l'initiale du mois.
/// Absente avec moins de deux mois.
List<Widget> statementsStripSection(
  BuildContext pContext,
  AppLocalizations pTexts, {
  required List<CashFlowMonth> pMonths,
}) {
  if (pMonths.length < 2) {
    return const [];
  }
  final vLocale = Localizations.localeOf(pContext).toString();
  final vFormat = DateFormat.MMM(vLocale);

  return [
    const SizedBox(height: 16),
    Wrap(
      key: const Key('months-strip'),
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final vMonth in pMonths)
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.circle,
                key: Key('strip-${vMonth.month.year}-${vMonth.month.month}'),
                color: _color(pContext, monthLight(vMonth)),
              ),
              Text(vFormat.format(vMonth.month), style: Theme.of(pContext).textTheme.labelSmall),
            ],
          ),
      ],
    ),
  ];
}
