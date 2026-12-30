import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/career.dart';
import '../logic/grid_catchup.dart';
import '../logic/part_time_pension.dart';
import 'stat_tile.dart';

/// L'évolution de carrière en un coup d'œil : la jauge entre le niveau de la grille et le suivant,
/// puis la dernière hausse, le nombre de hausses sur deux ans et l'ancienneté.
class CareerRow extends StatelessWidget {
  const CareerRow({
    super.key,
    required this.status,
    required this.now,
    this.grossChangePermille,
    this.streakMonths = 0,
    this.gridCatchUp,
    this.pension,
    this.activityPercent = 100,
  });

  final CareerStatus status;
  final DateTime now;
  final int? grossChangePermille;

  /// Mois d'affilée où deux signaux au moins sont allumés.
  final int streakMonths;

  /// Hausse de la grille et de ton salaire depuis 2025 ; null quand on ne peut pas les comparer.
  final GridCatchUp? gridCatchUp;

  /// Trimestres validés et points de retraite complémentaire, avec le taux d'activité.
  final PensionView? pension;
  final int activityPercent;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vProgress = status.progressPercent;
    final vAgo = status.monthsSinceRaise(now);
    final vSeniority = status.seniorityMonths;
    if (vProgress == null && vAgo == null && vSeniority == null && pension == null) {
      return const SizedBox.shrink();
    }
    final vScheme = Theme.of(pContext).colorScheme;
    final vSignals = jobSearchSignals(status, grossChangePermille, now);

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
          if (vSignals.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Wrap(
                key: const Key('career-search'),
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Icon(
                    vSignals.length >= 2 ? Icons.travel_explore : Icons.visibility_outlined,
                    size: 18,
                    color: vSignals.length >= 2 ? Colors.orange : Colors.blueGrey,
                  ),
                  Text(
                    vSignals.length >= 2 ? vTexts.careerSearchNow : vTexts.careerSearchWatch,
                    style: Theme.of(
                      pContext,
                    ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  if (streakMonths >= 3)
                    Text(
                      vTexts.careerSearchSince(streakMonths),
                      key: const Key('career-streak'),
                      style: Theme.of(pContext).textTheme.bodySmall,
                    ),
                  for (final vSignal in vSignals)
                    Chip(
                      key: Key('career-signal-${vSignal.name}'),
                      visualDensity: VisualDensity.compact,
                      avatar: Icon(_icon(vSignal), size: 16),
                      label: Text(_label(vTexts, vSignal)),
                    ),
                ],
              ),
            ),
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
                  if (gridCatchUp != null)
                    SizedBox(
                      width: pBox.maxWidth,
                      child: StatTile(
                        key: const Key('career-grid'),
                        icon: gridCatchUp!.behind
                            ? Icons.warning_amber_rounded
                            : Icons.check_circle_outline,
                        color: gridCatchUp!.behind ? Colors.orange : Colors.green,
                        value:
                            '${_percent(gridCatchUp!.gridRisePermille)} · '
                            '${_percent(gridCatchUp!.salaryRisePermille)}',
                        caption: gridCatchUp!.behind
                            ? vTexts.careerGridBehind
                            : vTexts.careerGridFollowed,
                      ),
                    ),
                  if (pension != null)
                    SizedBox(
                      width: activityPercent < 100 ? vWidth : pBox.maxWidth,
                      child: StatTile(
                        key: const Key('career-quarters'),
                        icon: Icons.account_balance_outlined,
                        color: pension!.full ? Colors.green : Colors.orange,
                        value: vTexts.pensionQuarters(pension!.quarters),
                        caption: vTexts.pensionTitle,
                      ),
                    ),
                  if (pension != null && activityPercent < 100)
                    SizedBox(
                      width: vWidth,
                      child: StatTile(
                        key: const Key('career-points'),
                        icon: Icons.pie_chart_outline,
                        color: Colors.indigo,
                        value: '${pension!.pointsPercent} %',
                        caption: vTexts.pensionPoints,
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

  IconData _icon(JobSearchSignal pSignal) => switch (pSignal) {
    JobSearchSignal.noRaise => Icons.hourglass_empty,
    JobSearchSignal.noGrowth => Icons.trending_flat,
    JobSearchSignal.levelCeiling => Icons.vertical_align_top,
  };

  String _label(AppLocalizations pTexts, JobSearchSignal pSignal) => switch (pSignal) {
    JobSearchSignal.noRaise => pTexts.careerSignalNoRaise,
    JobSearchSignal.noGrowth => pTexts.careerSignalNoGrowth,
    JobSearchSignal.levelCeiling => pTexts.careerSignalCeiling,
  };

  String _percent(int pPermille) {
    final vNumber = (pPermille.abs() / 10).toStringAsFixed(1).replaceAll('.', ',');

    return '${pPermille >= 0 ? '+' : '−'}$vNumber %';
  }
}
