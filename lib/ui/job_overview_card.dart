import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/activity_log.dart';
import '../logic/convention_minimum.dart';
import '../logic/convention_rights.dart';
import '../logic/convention_rights_job.dart';
import '../logic/job_overview.dart';
import '../logic/money.dart';
import '../logic/payslip_job.dart';
import '../logic/payslips.dart';
import '../logic/rights_watch.dart';
import '../state/job_activity_store.dart';
import '../state/settings_controller.dart';
import 'payslips_screen.dart';
import 'rights_screen.dart';

/// « Mon emploi » dans Mon argent : le poste, la convention (avec ses droits), l'échelon, puis des
/// pastilles pour le salaire au taux d'activité et à temps plein, son évolution, les primes de
/// l'année, les congés et l'impôt prélevé, et ce qu'il y a à regarder.
class JobOverviewCard extends StatelessWidget {
  const JobOverviewCard({
    super.key,
    required this.settings,
    required this.ownerId,
    required this.slips,
    required this.now,
    this.job,
  });

  final SettingsController settings;
  final String ownerId;

  /// Les bulletins de la personne.
  final List<PayslipFacts> slips;
  final DateTime now;
  final JobFacts? job;

  static const _choices = [100, 90, 80, 70, 60, 50];

  Future<void> _chooseActivity(BuildContext pContext) async {
    final vTexts = AppLocalizations.of(pContext);
    final vChosen = await showDialog<int>(
      context: pContext,
      builder: (pDialog) => SimpleDialog(
        title: Text(vTexts.jobActivityTitle),
        children: [
          for (final vPercent in _choices)
            SimpleDialogOption(
              key: Key('job-activity-$vPercent'),
              onPressed: () => Navigator.pop(pDialog, vPercent),
              child: Text('$vPercent %'),
            ),
        ],
      ),
    );
    if (vChosen == null) {
      return;
    }
    await settings.setActivity(ownerId, vChosen);
    noteActivity('emploi', 'taux d\'activité réglé à $vChosen %');
  }

  Widget _pill(
    BuildContext pContext,
    String pKey,
    IconData pIcon,
    String pValue,
    String pTip, {
    Color? pColor,
  }) => Tooltip(
    message: pTip,
    triggerMode: TooltipTriggerMode.tap,
    child: Chip(
      key: Key(pKey),
      avatar: Icon(pIcon, size: 18, color: pColor ?? Theme.of(pContext).colorScheme.primary),
      label: Text(pValue),
    ),
  );

  Widget _line(BuildContext pContext, String pKey, IconData pIcon, String pText, {Color? pColor}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          key: Key(pKey),
          children: [
            Icon(pIcon, size: 20, color: pColor ?? Theme.of(pContext).colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(child: Text(pText)),
          ],
        ),
      );

  String _days(AppLocalizations pTexts, int pCenti) {
    final vDays = pCenti / 100;

    return pTexts.jobDaysShort(
      vDays == vDays.roundToDouble() ? vDays.round().toString() : vDays.toStringAsFixed(2),
    );
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);
    final vActivity = settings.activityOf(ownerId);
    final vOverview = jobOverview(slips, pActivityPercent: vActivity);
    final vJob = job;
    if (vOverview == null && vJob == null) {
      return const SizedBox.shrink();
    }
    final vMonths = vJob?.seniorityMonths(now);
    final vRights = vJob == null ? null : rightsForJob(vJob, now);
    final vProfile = vJob == null
        ? null
        : syntecProfile(vJob.convention, vJob.coefficient, vMonths);
    final vMinimum = vJob == null
        ? null
        : syntecMinimum(vJob, vOverview?.fullTimeGrossCents ?? vOverview?.grossCents, now);
    final vStep = vProfile == null ? null : nextRightStep(vJob!.enteredOn, vProfile.isManager, now);
    final vGrade = [
      if (vJob?.status != null) vJob!.status!,
      if (vJob?.position != null) vTexts.jobPosition(vJob!.position!),
      if (vJob?.coefficient != null) vTexts.jobCoefficient(vJob!.coefficient!),
    ].join(' · ');
    final vChange = vOverview?.grossChangePermille;
    final vLast = slips.isEmpty
        ? null
        : (([...slips]..sort((pA, pB) => pA.period.compareTo(pB.period))).last);
    final vScheme = Theme.of(pContext).colorScheme;

    return Card(
      key: const Key('job-overview'),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.work_outline, color: vScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    vJob?.title ?? vJob?.employer ?? vTexts.jobOverviewTitle,
                    style: Theme.of(pContext).textTheme.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                ActionChip(
                  key: const Key('job-activity'),
                  avatar: const Icon(Icons.pie_chart_outline, size: 18),
                  label: Text('$vActivity %'),
                  tooltip: vTexts.jobActivityTitle,
                  onPressed: () => _chooseActivity(pContext),
                ),
              ],
            ),
            if (vJob?.employer != null && vJob?.title != null)
              _line(pContext, 'job-ov-employer', Icons.business_outlined, vJob!.employer!),
            if (vGrade.isNotEmpty) _line(pContext, 'job-ov-grade', Icons.badge_outlined, vGrade),
            if (vJob?.convention != null)
              Row(
                key: const Key('job-ov-convention'),
                children: [
                  Icon(Icons.menu_book_outlined, size: 20, color: vScheme.primary),
                  const SizedBox(width: 12),
                  Expanded(child: Text(vJob!.convention!)),
                  if (vRights != null)
                    IconButton(
                      key: const Key('job-ov-rights'),
                      icon: const Icon(Icons.open_in_new),
                      tooltip: vTexts.rightsOpen,
                      onPressed: () => Navigator.of(pContext).push(
                        MaterialPageRoute<void>(builder: (_) => RightsScreen(rights: vRights)),
                      ),
                    ),
                ],
              ),
            if (vOverview != null) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 0,
                children: [
                  if (vOverview.grossCents != null)
                    _pill(
                      pContext,
                      'job-pill-gross',
                      Icons.payments_outlined,
                      money(vOverview.grossCents!),
                      vTexts.jobGross,
                    ),
                  if (vOverview.fullTimeGrossCents != null)
                    _pill(
                      pContext,
                      'job-pill-fulltime',
                      Icons.all_inclusive,
                      money(vOverview.fullTimeGrossCents!),
                      vTexts.jobFullTime,
                    ),
                  if (vChange != null)
                    _pill(
                      pContext,
                      'job-pill-change',
                      vChange >= 0 ? Icons.trending_up : Icons.trending_down,
                      '${vChange >= 0 ? '+' : ''}${(vChange / 10).toStringAsFixed(1)} %',
                      vTexts.jobGrossChange,
                    ),
                  if (vOverview.bonusYearCents > 0)
                    _pill(
                      pContext,
                      'job-pill-bonus',
                      Icons.card_giftcard,
                      money(vOverview.bonusYearCents),
                      vTexts.jobBonusYear,
                    ),
                  if (vOverview.leaveCurCenti != null)
                    _pill(
                      pContext,
                      'job-pill-leave',
                      Icons.beach_access_outlined,
                      _days(vTexts, vOverview.leaveCurCenti!),
                      vTexts.jobLeaveBalance,
                    ),
                  if (vOverview.taxCents != null)
                    _pill(
                      pContext,
                      'job-pill-tax',
                      Icons.account_balance_outlined,
                      '${money(vOverview.taxCents!)}'
                          '${vOverview.taxRatePermille == null ? '' : ' · ${(vOverview.taxRatePermille! / 10).toStringAsFixed(1)} %'}',
                      vTexts.jobTaxWithheld,
                    ),
                ],
              ),
            ],
            if (vMinimum?.verdict == MinimumVerdict.below)
              _line(
                pContext,
                'job-ov-minimum',
                Icons.warning_amber_rounded,
                vTexts.jobMinimumLow(money(vMinimum!.dueCents), money(vMinimum.gapCents)),
                pColor: Colors.orange,
              ),
            if (vStep != null)
              _line(
                pContext,
                'job-ov-step',
                Icons.event_available_outlined,
                vTexts.rightStepSoon(
                  MaterialLocalizations.of(pContext).formatShortDate(vStep.at),
                  vStep.years,
                ),
              ),
            if (leaveBelowMinimum(vProfile, vLast))
              _line(
                pContext,
                'job-ov-leave-low',
                Icons.warning_amber_rounded,
                vTexts.rightLeaveLow,
                pColor: Colors.orange,
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const Key('job-ov-payslips'),
                icon: const Icon(Icons.fact_check_outlined),
                label: Text(vTexts.payslipsTitle),
                onPressed: () => Navigator.of(
                  pContext,
                ).push(MaterialPageRoute<void>(builder: (_) => PayslipsScreen(settings: settings))),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
