import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/activity_log.dart';
import '../logic/career.dart';
import '../logic/career_watch.dart';
import '../logic/convention_minimum.dart';
import '../logic/contract_check.dart';
import '../logic/convention_rights.dart';
import '../logic/convention_rights_job.dart';
import '../logic/grid_catchup.dart';
import '../logic/job_overview.dart';
import '../logic/part_time_pension.dart';
import '../logic/profit_share.dart';
import '../logic/raise_request.dart';
import '../logic/money.dart';
import '../logic/payslip_digest.dart';
import '../logic/work_contract.dart';
import '../logic/payslip_job.dart';
import '../logic/payslips.dart';
import '../logic/rights_watch.dart';
import '../logic/salary_trend.dart';
import '../state/job_activity_store.dart';
import '../state/papers_controller.dart';
import '../state/work_contract_store.dart';
import '../state/settings_controller.dart';
import '../storage/file_sharer.dart';
import '../storage/pc_bridge_store.dart';
import 'activity_simulator_screen.dart';
import 'career_row.dart';
import 'contract_gaps_dialog.dart';
import 'leave_planner_screen.dart';
import 'offer_compare_screen.dart';
import 'payslips_screen.dart';
import 'profit_share_screen.dart';
import 'raise_request_screen.dart';
import 'review_sheet_share.dart';
import 'rights_screen.dart';
import 'salary_trend_chart.dart';

/// « Mon emploi », directement dans l'onglet Argent : le poste, la convention (avec ses droits), l'échelon, puis des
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
    this.papers,
    this.pcBridge,
  });

  final SettingsController settings;
  final String ownerId;

  /// Les bulletins de la personne.
  final List<PayslipFacts> slips;
  final DateTime now;
  final JobFacts? job;

  /// Pour ranger la fiche d'entretien et ses pièces dans le dossier « Entretien ».
  final PapersController? papers;

  /// Pont vers le PC, pour reprendre l'offre que Tremplin y a posée.
  final PcBridgeStore? pcBridge;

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

  /// Une tuile chiffrée : pastille d'icône colorée, valeur en grand, un mot dessous.
  Widget _stat(
    BuildContext pContext,
    String pKey,
    IconData pIcon,
    Color pColor,
    String pValue,
    String pCaption,
  ) => Container(
    key: Key(pKey),
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: pColor.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: pColor.withValues(alpha: 0.25),
          child: Icon(pIcon, size: 18, color: pColor),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  pValue,
                  maxLines: 1,
                  style: Theme.of(
                    pContext,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Text(pCaption, style: Theme.of(pContext).textTheme.bodySmall),
            ],
          ),
        ),
      ],
    ),
  );

  /// L'anneau du taux d'activité : la part du temps plein, appuyer pour la changer.
  Widget _ring(BuildContext pContext, int pPercent) => Tooltip(
    message: AppLocalizations.of(pContext).jobActivityTitle,
    child: InkResponse(
      key: const Key('job-activity'),
      onTap: () => _chooseActivity(pContext),
      child: SizedBox(
        width: 52,
        height: 52,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.expand(
              child: CircularProgressIndicator(
                value: pPercent / 100,
                strokeWidth: 6,
                strokeCap: StrokeCap.round,
                backgroundColor: Theme.of(pContext).colorScheme.surfaceContainerHighest,
              ),
            ),
            Text(
              '$pPercent %',
              style: Theme.of(
                pContext,
              ).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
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
      return Card(
        key: const Key('job-empty'),
        margin: const EdgeInsets.only(bottom: 12),
        child: ListTile(
          leading: const CircleAvatar(child: Icon(Icons.work_outline)),
          title: Text(vTexts.jobEmptyTitle),
          subtitle: Text(vTexts.jobEmptyHint),
          trailing: const Icon(Icons.add_circle_outline),
          onTap: () => Navigator.of(
            pContext,
          ).push(MaterialPageRoute<void>(builder: (_) => PayslipsScreen(settings: settings))),
        ),
      );
    }
    final vMonths = vJob?.seniorityMonths(now);
    final vRights = vJob == null ? null : rightsForJob(vJob, now);
    final vProfile = vJob == null
        ? null
        : syntecProfile(vJob.convention, vJob.coefficient, vMonths);
    final vMinimum = vJob == null
        ? null
        : syntecMinimum(vJob, vOverview?.fullTimeGrossCents ?? vOverview?.grossCents, now);
    final vStep = vProfile == null
        ? null
        : nextRightStep(vJob!.enteredOn, vProfile.isManager, now, pWithinDays: 3650);
    final vCareer = careerStatus(
      pJob: vJob,
      pSlips: slips,
      pFullTimeGrossCents: vOverview?.fullTimeGrossCents ?? vOverview?.grossCents,
      pNow: now,
    );
    final vGrid = gridCatchUp(pJob: vJob, pSlips: slips, pActivityPercent: vActivity);
    final vRaise = raiseFacts(pStatus: vCareer, pGrid: vGrid, pNow: now);
    final vContract = workContractOf(settings, ownerId);
    final vTrialEnd = vContract?.trialEnd(vJob?.enteredOn);
    final vGaps = contractGaps(pContract: vContract, pOverview: vOverview, pJob: vJob, pNow: now);
    final vDigest = payslipDigest(slips);
    final vProfitLast = profitShareOfYear(slips, now.year - 1);
    final vLevelNow = vJob == null ? null : syntecLevel(vJob.coefficient);
    final vNextLevel = vJob == null || !isSyntec(vJob.convention)
        ? null
        : nextSyntecLevel(vJob.coefficient);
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
                CircleAvatar(
                  radius: 22,
                  backgroundColor: vScheme.primary.withValues(alpha: 0.15),
                  child: Icon(Icons.work_outline, color: vScheme.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vJob?.title ?? vJob?.employer ?? vTexts.jobOverviewTitle,
                        style: Theme.of(
                          pContext,
                        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (vJob?.employer != null && vJob?.title != null)
                        Text(
                          vJob!.employer!,
                          key: const Key('job-ov-employer'),
                          style: Theme.of(pContext).textTheme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                _ring(pContext, vOverview?.activityPercent ?? vActivity),
              ],
            ),
            if (vOverview?.grossCents != null) ...[
              const SizedBox(height: 14),
              Row(
                key: const Key('job-ov-hero'),
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    money(vOverview!.grossCents!),
                    key: const Key('job-pill-gross'),
                    style: Theme.of(
                      pContext,
                    ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(vTexts.jobGross, style: Theme.of(pContext).textTheme.bodySmall),
                  ),
                  if (vOverview.fullTimeGrossCents != null) ...[
                    const Spacer(),
                    Icon(Icons.all_inclusive, size: 16, color: vScheme.primary),
                    const SizedBox(width: 4),
                    Text(
                      money(vOverview.fullTimeGrossCents!),
                      key: const Key('job-pill-fulltime'),
                      style: Theme.of(pContext).textTheme.titleSmall,
                    ),
                  ],
                  if (vOverview.fullTimeGrossCents == null) const Spacer(),
                  IconButton(
                    key: const Key('job-ov-simulate'),
                    icon: const Icon(Icons.tune),
                    tooltip: vTexts.jobSimulate,
                    onPressed: () => Navigator.of(pContext).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            ActivitySimulatorScreen(overview: vOverview, now: now, job: vJob),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (vGrade.isNotEmpty) ...[
              const SizedBox(height: 12),
              _line(pContext, 'job-ov-grade', Icons.badge_outlined, vGrade),
            ],
            if (vLast?.smicPercent != null) ...[
              const SizedBox(height: 12),
              _line(
                pContext,
                'job-ov-smic',
                Icons.percent,
                vTexts.jobSmicPercent(vLast!.smicPercent!),
              ),
            ],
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
            if (salaryTrend(slips).length >= 2) ...[
              const SizedBox(height: 8),
              SalaryTrendChart(
                points: salaryTrend(slips),
                minimumCents: vJob == null
                    ? null
                    : _scaledMinimum(syntecMinimum(vJob, null, now), vActivity),
              ),
            ],
            if (vOverview != null) ...[
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (pContext, pBox) {
                  final vWidth = (pBox.maxWidth - 8) / 2;
                  final vTiles = <Widget>[
                    if (vOverview.netCents != null)
                      _stat(
                        pContext,
                        'job-pill-net',
                        Icons.payments_outlined,
                        Colors.green,
                        money(vOverview.netCents!),
                        vTexts.jobCapNet,
                      ),
                    if (vChange != null)
                      _stat(
                        pContext,
                        'job-pill-change',
                        vChange >= 0 ? Icons.trending_up : Icons.trending_down,
                        vChange >= 0 ? Colors.green : Colors.red,
                        '${vChange >= 0 ? '+' : ''}${(vChange / 10).toStringAsFixed(1)} %',
                        vTexts.jobCapChange,
                      ),
                    if (vOverview.bonusYearCents > 0)
                      _stat(
                        pContext,
                        'job-pill-bonus',
                        Icons.card_giftcard,
                        Colors.purple,
                        money(vOverview.bonusYearCents),
                        vTexts.jobCapBonus,
                      ),
                    if (vOverview.profitShareYearCents > 0)
                      _stat(
                        pContext,
                        'job-pill-profit-share',
                        Icons.savings_outlined,
                        Colors.teal,
                        money(vOverview.profitShareYearCents),
                        vTexts.jobCapProfitShare,
                      ),
                    if (vDigest?.netDiffCents != null)
                      _stat(
                        pContext,
                        'job-pill-net-delta',
                        vDigest!.netDiffCents! >= 0 ? Icons.trending_up : Icons.trending_down,
                        vDigest.netDiffCents! >= 0 ? Colors.green : Colors.red,
                        '${vDigest.netDiffCents! >= 0 ? '+' : '−'}${money(vDigest.netDiffCents!.abs())}',
                        vTexts.jobCapNetDelta,
                      ),
                    if (vDigest?.leaveDiffCenti != null && vDigest!.leaveDiffCenti! != 0)
                      _stat(
                        pContext,
                        'job-pill-leave-delta',
                        Icons.beach_access_outlined,
                        vDigest.leaveDiffCenti! > 0 ? Colors.blue : Colors.blueGrey,
                        '${vDigest.leaveDiffCenti! > 0 ? '+' : '−'}${_days(vTexts, vDigest.leaveDiffCenti!.abs())}',
                        vTexts.jobCapLeaveDelta,
                      ),
                    if (vContract?.type != null)
                      _stat(
                        pContext,
                        'job-pill-contract',
                        Icons.assignment_outlined,
                        Colors.indigo,
                        vContract!.type == ContractType.cdi ? 'CDI' : 'CDD',
                        vContract.endsOn == null
                            ? vTexts.jobCapContract
                            : DateFormat.yMMMd(vLanguage).format(vContract.endsOn!),
                      ),
                    if (vTrialEnd != null && vTrialEnd.isAfter(now))
                      _stat(
                        pContext,
                        'job-pill-trial',
                        Icons.hourglass_bottom,
                        Colors.orange,
                        DateFormat.yMMMd(vLanguage).format(vTrialEnd),
                        vTexts.jobCapTrialEnd,
                      ),
                    if (vContract?.noticeMonths != null)
                      _stat(
                        pContext,
                        'job-pill-notice',
                        Icons.event_busy_outlined,
                        Colors.blueGrey,
                        vTexts.jobNoticeMonths(vContract!.noticeMonths!),
                        vTexts.jobCapNotice,
                      ),
                    if (vContract?.weeklyHours != null)
                      _stat(
                        pContext,
                        'job-pill-hours',
                        Icons.schedule,
                        Colors.teal,
                        '${vContract!.weeklyHours} h',
                        vTexts.jobCapHours,
                      ),
                    if (contractCanBeChecked(vContract))
                      InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: vGaps.isEmpty ? null : () => showContractGaps(pContext, vGaps),
                        child: _stat(
                          pContext,
                          'job-pill-check',
                          vGaps.isEmpty ? Icons.verified_outlined : Icons.rule,
                          vGaps.isEmpty ? Colors.green : Colors.orange,
                          vGaps.isEmpty ? vTexts.jobCheckOk : '${vGaps.length}',
                          vTexts.jobCapCheck,
                        ),
                      ),
                    if (vOverview.leaveCurCenti != null)
                      _stat(
                        pContext,
                        'job-pill-leave',
                        Icons.beach_access_outlined,
                        Colors.blue,
                        _days(vTexts, vOverview.leaveCurCenti!),
                        vTexts.jobCapLeave,
                      ),
                    if (vOverview.taxCents != null || vOverview.taxRatePermille != null)
                      _stat(
                        pContext,
                        'job-pill-tax',
                        Icons.account_balance_outlined,
                        Colors.orange,
                        [
                          if (vOverview.taxCents != null) money(vOverview.taxCents!),
                          if (vOverview.taxRatePermille != null)
                            '${(vOverview.taxRatePermille! / 10).toStringAsFixed(1)} %',
                        ].join(' · '),
                        vTexts.jobCapTax,
                      ),
                  ];

                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [for (final vTile in vTiles) SizedBox(width: vWidth, child: vTile)],
                  );
                },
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
            if (vNextLevel != null && vLevelNow != null)
              _line(
                pContext,
                'job-ov-next-level',
                Icons.trending_up,
                vTexts.jobNextLevel(
                  vNextLevel.coefficient,
                  money(vNextLevel.minimumCents - vLevelNow.minimumCents),
                ),
              ),
            CareerRow(
              status: vCareer,
              now: now,
              grossChangePermille: vOverview?.grossChangePermille,
              gridCatchUp: vGrid,
              pension: pensionView(
                pYear: now.year,
                pMonthlyGrossCents: vOverview?.grossCents,
                pActivityPercent: vActivity,
              ),
              activityPercent: vActivity,
              streakMonths: searchStreakMonths(
                pJob: vJob,
                pSlips: slips,
                pActivityPercent: vActivity,
                pNow: now,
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
            Wrap(
              spacing: 8,
              children: [
                TextButton.icon(
                  key: const Key('job-ov-leave'),
                  icon: const Icon(Icons.beach_access_outlined),
                  label: Text(vTexts.leaveTitle),
                  onPressed: () => Navigator.of(pContext).push(
                    MaterialPageRoute<void>(
                      builder: (_) => LeavePlannerScreen(
                        settings: settings,
                        ownerId: ownerId,
                        slips: slips,
                        now: now,
                      ),
                    ),
                  ),
                ),
                if (vOverview != null && (vOverview.profitShareYearCents > 0 || vProfitLast > 0))
                  TextButton.icon(
                    key: const Key('job-ov-profit'),
                    icon: const Icon(Icons.savings_outlined),
                    label: Text(vTexts.profitTitle),
                    onPressed: () => Navigator.of(pContext).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ProfitShareScreen(
                          thisYearCents: vOverview.profitShareYearCents,
                          lastYearCents: vProfitLast,
                          taxPermille: vOverview.taxRatePermille,
                        ),
                      ),
                    ),
                  ),
                TextButton.icon(
                  key: const Key('job-ov-review'),
                  icon: const Icon(Icons.event_note_outlined),
                  label: Text(vTexts.reviewButton),
                  onPressed: () => shareReviewSheet(
                    pContext,
                    pOverview: vOverview,
                    pCareer: vCareer,
                    pGrid: vGrid,
                    pNow: now,
                    pSharer: const SystemFileSharer(),
                    pPapers: papers,
                    pOwnerId: ownerId,
                  ),
                ),
                if (vRaise.hasAny)
                  TextButton.icon(
                    key: const Key('job-ov-raise'),
                    icon: const Icon(Icons.request_quote_outlined),
                    label: Text(vTexts.raiseTitle),
                    onPressed: () => Navigator.of(pContext).push(
                      MaterialPageRoute<void>(builder: (_) => RaiseRequestScreen(facts: vRaise)),
                    ),
                  ),
                if (vOverview?.grossCents != null)
                  TextButton.icon(
                    key: const Key('job-ov-offer'),
                    icon: const Icon(Icons.travel_explore),
                    label: Text(vTexts.offerTitle),
                    onPressed: () => Navigator.of(pContext).push(
                      MaterialPageRoute<void>(
                        builder: (_) => OfferCompareScreen(
                          overview: vOverview!,
                          now: now,
                          job: vJob,
                          currentLeaveDays: settings.payslipLeaveCenti ~/ 100,
                          settings: settings,
                          ownerId: ownerId,
                          proofs: papers?.proofs,
                          pcBridge: pcBridge,
                        ),
                      ),
                    ),
                  ),
                TextButton.icon(
                  key: const Key('job-ov-payslips'),
                  icon: const Icon(Icons.fact_check_outlined),
                  label: Text(vTexts.payslipsTitle),
                  onPressed: () => Navigator.of(pContext).push(
                    MaterialPageRoute<void>(builder: (_) => PayslipsScreen(settings: settings)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  int? _scaledMinimum(ConventionMinimum? pMinimum, int pActivity) =>
      pMinimum == null ? null : (pMinimum.dueCents * pActivity / 100).round();
}
