import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/activity_log.dart';
import '../logic/job_overview.dart';
import '../logic/leave_planner.dart';
import '../logic/payslips.dart';
import '../state/job_activity_store.dart';
import '../state/settings_controller.dart';
import 'stat_tile.dart';

/// « Congés » : les soldes et le temps qu'il reste avant la fin de la période, les jours de
/// fractionnement, puis les meilleures périodes à poser (le plus de repos pour le moins de jours),
/// avec le jour non travaillé d'un temps partiel.
class LeavePlannerScreen extends StatefulWidget {
  const LeavePlannerScreen({
    super.key,
    required this.settings,
    required this.ownerId,
    required this.slips,
    required this.now,
  });

  final SettingsController settings;
  final String ownerId;
  final List<PayslipFacts> slips;
  final DateTime now;

  @override
  State<LeavePlannerScreen> createState() => _LeavePlannerScreenState();
}

class _LeavePlannerScreenState extends State<LeavePlannerScreen> {
  /// Année choisie à la main ; sinon la première qui a des périodes à proposer.
  int? _chosenYear;

  String _days(int pCenti) {
    final vDays = pCenti / 100;

    return vDays == vDays.roundToDouble() ? '${vDays.round()}' : vDays.toStringAsFixed(2);
  }

  Future<void> _setOffDay(int? pWeekday) async {
    await widget.settings.setOffWeekday(widget.ownerId, pWeekday);
    noteActivity('conges', 'jour non travaillé réglé : ${pWeekday ?? 'aucun'}');
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vOverview = jobOverview(
      widget.slips,
      pActivityPercent: widget.settings.activityOf(widget.ownerId),
    );
    final vEnd = leavePeriodEnd(widget.now);
    final vDaysLeft = vEnd
        .difference(DateTime(widget.now.year, widget.now.month, widget.now.day))
        .inDays;
    final vPrev = vOverview?.leavePrevCenti;
    final vCur = vOverview?.leaveCurCenti;
    final vOffDay = widget.settings.offWeekdayOf(widget.ownerId);
    final vPartTime = (vOverview?.activityPercent ?? 100) < 100;
    final vBudget = (((vPrev ?? 0) + (vCur ?? 0)) / 100).ceil().clamp(2, 10);
    List<LeaveWindow> windowsOf(int pYear) => bestLeaveWindows(
      pFrom: pYear == widget.now.year ? widget.now : DateTime(pYear),
      pTo: DateTime(pYear, 12, 31),
      pMaxLeaveDays: vBudget,
      pOffWeekdays: {?(vPartTime ? vOffDay : null)},
    );
    final vYear =
        _chosenYear ?? (windowsOf(widget.now.year).isEmpty ? widget.now.year + 1 : widget.now.year);
    final vWindows = windowsOf(vYear);
    final vShort = DateFormat.MMMd(vLanguage);
    final vFull = DateFormat.yMMMd(vLanguage);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.leaveTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          LayoutBuilder(
            builder: (pContext, pBox) {
              final vWidth = (pBox.maxWidth - 8) / 2;

              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (vPrev != null)
                    SizedBox(
                      width: vWidth,
                      child: StatTile(
                        key: const Key('leave-prev'),
                        icon: Icons.hourglass_bottom,
                        color: vPrev > 0 ? Colors.orange : Colors.green,
                        value: vTexts.jobDaysShort(_days(vPrev)),
                        caption: vTexts.leaveCapPrev,
                      ),
                    ),
                  if (vCur != null)
                    SizedBox(
                      width: vWidth,
                      child: StatTile(
                        key: const Key('leave-cur'),
                        icon: Icons.beach_access_outlined,
                        color: Colors.blue,
                        value: vTexts.jobDaysShort(_days(vCur)),
                        caption: vTexts.leaveCapCur,
                      ),
                    ),
                  SizedBox(
                    width: vWidth,
                    child: StatTile(
                      key: const Key('leave-left'),
                      icon: Icons.event_outlined,
                      color: vDaysLeft < 60 && (vPrev ?? 0) > 0 ? Colors.red : Colors.teal,
                      value: vTexts.jobDaysShort('$vDaysLeft'),
                      caption: vTexts.leaveCapLeft(vFull.format(vEnd)),
                    ),
                  ),
                  SizedBox(
                    width: vWidth,
                    child: StatTile(
                      key: const Key('leave-fraction'),
                      icon: Icons.call_split,
                      color: Colors.purple,
                      value: vTexts.leaveFractionValue,
                      caption: vTexts.leaveCapFraction,
                    ),
                  ),
                ],
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(vTexts.leaveFractionHint, style: Theme.of(pContext).textTheme.bodySmall),
          ),
          if (vPartTime) ...[
            const SizedBox(height: 16),
            Text(vTexts.leaveOffDay, style: Theme.of(pContext).textTheme.titleSmall),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  key: const Key('leave-off-none'),
                  label: Text(vTexts.leaveOffNone),
                  selected: vOffDay == null,
                  onSelected: (_) => _setOffDay(null),
                ),
                for (var vDay = 1; vDay <= 5; vDay++)
                  ChoiceChip(
                    key: Key('leave-off-$vDay'),
                    label: Text(DateFormat.E(vLanguage).format(DateTime(2024, 1, vDay))),
                    selected: vOffDay == vDay,
                    onSelected: (_) => _setOffDay(vDay),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                key: const Key('leave-off-hint'),
                children: [
                  Icon(
                    vOffDay == null ? Icons.info_outline : Icons.event_busy_outlined,
                    size: 18,
                    color: vOffDay == null ? Colors.orange : null,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      vOffDay == null ? vTexts.leaveOffDayMissing : vTexts.leaveOffDayCharged,
                      style: Theme.of(pContext).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(vTexts.leaveBestTitle, style: Theme.of(pContext).textTheme.titleMedium),
              ),
              for (final vChoice in [widget.now.year, widget.now.year + 1])
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: ChoiceChip(
                    key: Key('leave-year-$vChoice'),
                    label: Text('$vChoice'),
                    selected: vYear == vChoice,
                    onSelected: (_) => setState(() => _chosenYear = vChoice),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (vWindows.isEmpty)
            Padding(
              key: const Key('leave-none'),
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Column(
                children: [
                  Icon(Icons.event_busy_outlined, size: 40, color: Theme.of(pContext).hintColor),
                  const SizedBox(height: 8),
                  Text(
                    vTexts.leaveNone,
                    textAlign: TextAlign.center,
                    style: Theme.of(pContext).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          for (final vWindow in vWindows)
            Card(
              key: Key('leave-window-${vWindow.start.millisecondsSinceEpoch}'),
              child: ListTile(
                leading: const Icon(Icons.date_range),
                title: Text(
                  vTexts.leaveWindowRest(
                    vShort.format(vWindow.restStart),
                    vShort.format(vWindow.restEnd),
                  ),
                ),
                subtitle: Wrap(
                  spacing: 12,
                  children: [
                    Text(
                      vWindow.start == vWindow.end
                          ? vTexts.leavePoseOne(vShort.format(vWindow.start))
                          : vTexts.leavePoseRange(
                              vShort.format(vWindow.start),
                              vShort.format(vWindow.end),
                            ),
                    ),
                    if (vWindow.chargedDays > vWindow.leaveDays)
                      Text(vTexts.leaveWindowOffCharged(vWindow.chargedDays - vWindow.leaveDays)),
                    if (fractionBonus(vWindow.outsideDays) > 0)
                      Text(vTexts.leaveWindowFraction(fractionBonus(vWindow.outsideDays))),
                  ],
                ),
                trailing: Chip(
                  avatar: const Icon(Icons.weekend_outlined, size: 18),
                  label: Text(vTexts.leaveWindowRatio(vWindow.restDays, vWindow.chargedDays)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
