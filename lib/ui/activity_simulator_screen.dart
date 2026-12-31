import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/convention_minimum.dart';
import '../logic/job_overview.dart';
import '../logic/money.dart';
import '../logic/part_time_pension.dart';
import '../logic/payslip_job.dart';
import 'stat_tile.dart';

/// « Et si je travaillais à… ? » : le brut et le net estimés à un autre taux d'activité, l'écart avec
/// aujourd'hui et la place par rapport au minimum de la convention. Une estimation, pas une paie.
class ActivitySimulatorScreen extends StatefulWidget {
  const ActivitySimulatorScreen({super.key, required this.overview, required this.now, this.job});

  final JobOverview overview;
  final DateTime now;
  final JobFacts? job;

  @override
  State<ActivitySimulatorScreen> createState() => _ActivitySimulatorScreenState();
}

class _ActivitySimulatorScreenState extends State<ActivitySimulatorScreen> {
  static const _choices = [50, 60, 70, 80, 90, 100];
  late int _percent = widget.overview.activityPercent;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    String money(int pCents) =>
        formatMoney(pCents, pLanguage: Localizations.localeOf(pContext).languageCode);
    final vSim = simulateActivity(widget.overview, _percent);
    final vNow = widget.overview;
    final vJob = widget.job;
    final vLevel = vJob == null ? null : syntecMinimum(vJob, null, widget.now);
    final vMinimum = vLevel == null ? null : (vLevel.dueCents * _percent / 100).round();
    final vGrossGap = vSim == null || vNow.grossCents == null
        ? null
        : vSim.grossCents - vNow.grossCents!;
    final vNetGap = vSim?.netCents == null || vNow.netCents == null
        ? null
        : vSim!.netCents! - vNow.netCents!;
    final vPension = vSim == null
        ? null
        : pensionView(
            pYear: widget.now.year,
            pMonthlyGrossCents: vSim.grossCents,
            pActivityPercent: _percent,
          );
    String signed(int pCents) => '${pCents >= 0 ? '+' : '−'}${money(pCents.abs())}';

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.simTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final vChoice in _choices)
                ChoiceChip(
                  key: Key('sim-$vChoice'),
                  label: Text('$vChoice %'),
                  selected: _percent == vChoice,
                  onSelected: (_) => setState(() => _percent = vChoice),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (vSim == null)
            Text(vTexts.simNoData)
          else
            LayoutBuilder(
              builder: (pContext, pBox) {
                final vWidth = (pBox.maxWidth - 8) / 2;

                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    SizedBox(
                      width: vWidth,
                      child: StatTile(
                        key: const Key('sim-gross'),
                        icon: Icons.payments_outlined,
                        color: Colors.amber,
                        value: money(vSim.grossCents),
                        caption: vGrossGap == null || _percent == vNow.activityPercent
                            ? vTexts.jobGross
                            : '${vTexts.jobGross} · ${signed(vGrossGap)}',
                      ),
                    ),
                    if (vSim.netCents != null)
                      SizedBox(
                        width: vWidth,
                        child: StatTile(
                          key: const Key('sim-net'),
                          icon: Icons.account_balance_wallet_outlined,
                          color: Colors.green,
                          value: money(vSim.netCents!),
                          caption: vNetGap == null || _percent == vNow.activityPercent
                              ? vTexts.simNet
                              : '${vTexts.simNet} · ${signed(vNetGap)}',
                        ),
                      ),
                    if (vMinimum != null)
                      SizedBox(
                        width: vWidth,
                        child: StatTile(
                          key: const Key('sim-minimum'),
                          icon: vSim.grossCents >= vMinimum
                              ? Icons.check_circle_outline
                              : Icons.warning_amber_rounded,
                          color: vSim.grossCents >= vMinimum ? Colors.green : Colors.orange,
                          value: money(vMinimum),
                          caption: vTexts.simMinimum,
                        ),
                      ),
                    if (vPension != null)
                      SizedBox(
                        width: vWidth,
                        child: StatTile(
                          key: const Key('sim-quarters'),
                          icon: Icons.account_balance_outlined,
                          color: vPension.full ? Colors.green : Colors.orange,
                          value: vTexts.pensionQuarters(vPension.quarters),
                          caption: vTexts.pensionTitle,
                        ),
                      ),
                    if (vPension != null)
                      SizedBox(
                        width: vWidth,
                        child: StatTile(
                          key: const Key('sim-points'),
                          icon: Icons.pie_chart_outline,
                          color: Colors.indigo,
                          value: '${vPension.pointsPercent} %',
                          caption: vTexts.pensionPoints,
                        ),
                      ),
                    SizedBox(
                      width: vWidth,
                      child: StatTile(
                        key: const Key('sim-leave'),
                        icon: Icons.beach_access_outlined,
                        color: Colors.blue,
                        value: vTexts.simLeaveSame,
                        caption: vTexts.simLeave,
                      ),
                    ),
                  ],
                );
              },
            ),
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(vTexts.simNote, style: Theme.of(pContext).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}
