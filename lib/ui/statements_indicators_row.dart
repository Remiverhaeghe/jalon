import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/statement_indicators.dart';

/// Rangée de repères colorés : ce qu'il faut savoir des relevés sans lire le détail.
class StatementsIndicatorsRow extends StatelessWidget {
  const StatementsIndicatorsRow({super.key, required this.indicators});

  final List<StatementIndicator> indicators;

  String _text(AppLocalizations pTexts, StatementIndicator pIndicator, String pLanguage) =>
      switch (pIndicator.kind) {
        IndicatorKind.kept => pTexts.indicatorKept(pIndicator.value),
        IndicatorKind.fixed => pTexts.indicatorFixed(pIndicator.value),
        IndicatorKind.unusual => pTexts.indicatorUnusual(pIndicator.value),
        IndicatorKind.balance => pTexts.indicatorBalance(
          formatMoney(pIndicator.value, pLanguage: pLanguage),
        ),
      };

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vColor = {
      IndicatorLevel.good: Colors.green.shade400,
      IndicatorLevel.warn: Colors.amber.shade600,
      IndicatorLevel.bad: Theme.of(pContext).colorScheme.error,
    };
    final vIcon = {
      IndicatorLevel.good: Icons.check_circle_outline,
      IndicatorLevel.warn: Icons.error_outline,
      IndicatorLevel.bad: Icons.cancel_outlined,
    };

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final vIndicator in indicators)
          Chip(
            key: Key('indicator-${vIndicator.kind.name}'),
            avatar: Icon(vIcon[vIndicator.level], color: vColor[vIndicator.level], size: 18),
            label: Text(_text(vTexts, vIndicator, vLanguage)),
          ),
      ],
    );
  }
}
