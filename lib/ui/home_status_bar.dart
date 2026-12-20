import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/home_status.dart';
import '../logic/late_papers.dart';
import '../logic/statement_indicators.dart';
import '../state/items_controller.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';

Color _levelColor(BuildContext pContext, IndicatorLevel pLevel) => switch (pLevel) {
  IndicatorLevel.good => Colors.green.shade400,
  IndicatorLevel.warn => Colors.amber.shade600,
  IndicatorLevel.bad => Theme.of(pContext).colorScheme.error,
};

/// Bandeau de l'accueil : un feu global et quatre pastilles chiffrées, lisibles sans une phrase.
class HomeStatusBar extends StatelessWidget {
  const HomeStatusBar({super.key, required this.items, this.settings, this.papers});

  final ItemsController items;
  final SettingsController? settings;
  final PapersController? papers;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vTiles = homeStatus(
      items.events,
      items.now,
      pBudget: settings?.budgetAlerts,
      pLatePapers: papers == null ? null : latePapers(papers!.data, items.now).length,
    );
    final vLevel = overallLevel(vTiles);
    final vColor = _levelColor(pContext, vLevel);
    final vTheme = Theme.of(pContext);
    final vWord = switch (vLevel) {
      IndicatorLevel.good => vTexts.statusGood,
      IndicatorLevel.warn => vTexts.statusWarn,
      IndicatorLevel.bad => vTexts.statusBad,
    };

    return Card(
      key: const Key('home-status'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Icon(
                  switch (vLevel) {
                    IndicatorLevel.good => Icons.check_circle,
                    IndicatorLevel.warn => Icons.error,
                    IndicatorLevel.bad => Icons.cancel,
                  },
                  color: vColor,
                  size: 36,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    vWord,
                    key: const Key('status-word'),
                    style: vTheme.textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final vTile in vTiles)
                  Expanded(
                    child: Column(
                      key: Key('status-${vTile.kind.name}'),
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _levelColor(pContext, vTile.level).withValues(alpha: 0.2),
                            border: Border.all(color: _levelColor(pContext, vTile.level), width: 2),
                          ),
                          child: Text('${vTile.count}', style: vTheme.textTheme.titleMedium),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          switch (vTile.kind) {
                            StatusKind.urgent => vTexts.statusUrgent,
                            StatusKind.budget => vTexts.statusBudget,
                            StatusKind.papers => vTexts.statusPapers,
                            StatusKind.warranties => vTexts.statusWarranties,
                          },
                          textAlign: TextAlign.center,
                          style: vTheme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
