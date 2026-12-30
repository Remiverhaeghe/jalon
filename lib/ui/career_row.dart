import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/career.dart';
import 'stat_tile.dart';

/// L'évolution de carrière en un coup d'œil : la jauge entre le niveau de la grille et le suivant,
/// puis la dernière hausse, le nombre de hausses sur deux ans et l'ancienneté.
class CareerRow extends StatelessWidget {
  const CareerRow({super.key, required this.status, required this.now});

  final CareerStatus status;
  final DateTime now;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vProgress = status.progressPercent;
    final vAgo = status.monthsSinceRaise(now);
    final vSeniority = status.seniorityMonths;
    if (vProgress == null && vAgo == null && vSeniority == null) {
      return const SizedBox.shrink();
    }
    final vScheme = Theme.of(pContext).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (vProgress != null && status.nextLevel != null) ...[
            Row(
              children: [
                Icon(Icons.stairs_outlined, size: 18, color: vScheme.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    vTexts.careerProgress(status.nextLevel!.coefficient),
                    key: const Key('career-next'),
                    style: Theme.of(pContext).textTheme.bodySmall,
                  ),
                ),
                Text('$vProgress %', key: const Key('career-percent')),
              ],
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(value: vProgress / 100, minHeight: 8),
            ),
            const SizedBox(height: 8),
          ],
          LayoutBuilder(
            builder: (pContext, pBox) {
              final vWidth = (pBox.maxWidth - 8) / 2;

              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (vAgo != null)
                    SizedBox(
                      width: vWidth,
                      child: StatTile(
                        key: const Key('career-raise'),
                        icon: Icons.trending_up,
                        color: vAgo > 24 ? Colors.orange : Colors.green,
                        value: vTexts.careerMonthsAgo(vAgo),
                        caption: vTexts.careerLastRaise,
                      ),
                    ),
                  if (vAgo != null)
                    SizedBox(
                      width: vWidth,
                      child: StatTile(
                        key: const Key('career-raises'),
                        icon: Icons.stacked_line_chart,
                        color: Colors.teal,
                        value: '${status.raisesLastTwoYears}',
                        caption: vTexts.careerRaises,
                      ),
                    ),
                  if (vSeniority != null)
                    SizedBox(
                      width: vWidth,
                      child: StatTile(
                        key: const Key('career-seniority'),
                        icon: Icons.workspace_premium_outlined,
                        color: Colors.indigo,
                        value: vTexts.careerYears(vSeniority ~/ 12),
                        caption: vTexts.careerSeniority,
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
