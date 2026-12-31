import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/convention_minimum.dart';
import '../logic/convention_rights.dart';
import '../logic/convention_rights_job.dart';
import '../logic/money.dart';
import '../logic/payslip_job.dart';
import '../logic/payslips.dart';
import '../logic/rights_watch.dart';
import 'figure_row.dart';
import 'rights_screen.dart';

/// Le poste lu sur les bulletins : employeur, emploi, statut, position, coefficient, convention et
/// ancienneté, avec les chiffres du dernier bulletin (brut, net imposable, coût pour l'employeur).
class JobCard extends StatelessWidget {
  const JobCard({
    super.key,
    required this.job,
    required this.last,
    required this.now,
    this.previous,
    this.onEdit,
  });

  final JobFacts job;

  /// Le dernier bulletin de la personne, pour ses chiffres ; null s'il n'en reste pas.
  final PayslipFacts? last;
  final DateTime now;

  /// Le poste d'avant le dernier changement ; ses écarts avec [job] s'affichent en tête.
  final JobFacts? previous;

  /// Ouvre la correction à la main du poste ; sans elle, pas de bouton.
  final VoidCallback? onEdit;

  static String _name(AppLocalizations pTexts, JobChange pChange) => switch (pChange) {
    JobChange.employer => pTexts.jobWhatEmployer,
    JobChange.title => pTexts.jobWhatTitle,
    JobChange.status => pTexts.jobWhatStatus,
    JobChange.position => pTexts.jobWhatPosition,
    JobChange.coefficient => pTexts.jobWhatCoefficient,
    JobChange.convention => pTexts.jobWhatConvention,
  };

  static String? _value(JobFacts pJob, JobChange pChange) => switch (pChange) {
    JobChange.employer => pJob.employer,
    JobChange.title => pJob.title,
    JobChange.status => pJob.status,
    JobChange.position => pJob.position,
    JobChange.coefficient => pJob.coefficient,
    JobChange.convention => pJob.convention,
  };

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vScheme = Theme.of(pContext).colorScheme;
    final vMonths = job.seniorityMonths(now);
    String money(int pCents) =>
        formatMoney(pCents, pLanguage: Localizations.localeOf(pContext).languageCode);
    // Le crayon flotte en haut à droite : la première ligne lui laisse la place, sans rangée vide.
    var vRoomForEdit = onEdit != null;
    Widget row(IconData pIcon, String? pText, String pKey) {
      if (pText == null) {
        return const SizedBox.shrink();
      }
      final vRight = vRoomForEdit ? 36.0 : 0.0;
      vRoomForEdit = false;

      return Padding(
        padding: EdgeInsets.only(top: 3, bottom: 3, right: vRight),
        child: Row(
          key: Key(pKey),
          children: [
            Icon(pIcon, size: 20, color: vScheme.primary),
            const SizedBox(width: 12),
            Expanded(child: Text(pText)),
          ],
        ),
      );
    }

    final vMinimum = syntecMinimum(job, last?.grossCents, now);
    final vRightsList = rightsForJob(job, now);
    final vRights = syntecProfile(job.convention, job.coefficient, vMonths);
    final vStep = vRights == null ? null : nextRightStep(job.enteredOn, vRights.isManager, now);
    final vGrade = [
      if (job.status != null) job.status!,
      if (job.position != null) vTexts.jobPosition(job.position!),
      if (job.coefficient != null) vTexts.jobCoefficient(job.coefficient!),
    ].join(' · ');

    return Card(
      key: const Key('job-card'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final vChange
                    in previous == null ? const <JobChange>[] : job.changesFrom(previous!))
                  row(
                    Icons.trending_up,
                    vTexts.jobChanged(
                      _name(vTexts, vChange),
                      _value(previous!, vChange) ?? '',
                      _value(job, vChange) ?? '',
                    ),
                    'job-change-${vChange.name}',
                  ),
                row(Icons.business_outlined, job.employer, 'job-employer'),
                row(Icons.work_outline, job.title, 'job-title'),
                row(Icons.badge_outlined, vGrade.isEmpty ? null : vGrade, 'job-grade'),
                row(Icons.menu_book_outlined, job.convention, 'job-convention'),
                if (vMinimum != null)
                  row(
                    switch (vMinimum.verdict) {
                      MinimumVerdict.below => Icons.warning_amber_rounded,
                      MinimumVerdict.above => Icons.check_circle_outline,
                      null => Icons.balance_outlined,
                    },
                    switch (vMinimum.verdict) {
                      MinimumVerdict.below => vTexts.jobMinimumLow(
                        money(vMinimum.dueCents),
                        money(vMinimum.gapCents),
                      ),
                      MinimumVerdict.above => vTexts.jobMinimumOk(money(vMinimum.dueCents)),
                      null => vTexts.jobMinimum(money(vMinimum.dueCents)),
                    },
                    'job-minimum',
                  ),
                row(
                  Icons.hourglass_bottom,
                  vMonths == null ? null : vTexts.jobSeniority(vMonths ~/ 12, vMonths % 12),
                  'job-seniority',
                ),
                row(
                  Icons.event_available_outlined,
                  vStep == null
                      ? null
                      : vTexts.rightStepSoon(
                          MaterialLocalizations.of(pContext).formatShortDate(vStep.at),
                          vStep.years,
                        ),
                  'job-step',
                ),
                if (leaveBelowMinimum(vRights, last))
                  row(Icons.warning_amber_rounded, vTexts.rightLeaveLow, 'job-leave-low'),
                if (vRightsList != null)
                  InkWell(
                    key: const Key('job-rights'),
                    onTap: () => Navigator.of(pContext).push(
                      MaterialPageRoute<void>(builder: (_) => RightsScreen(rights: vRightsList)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Icon(Icons.fact_check_outlined, size: 20, color: vScheme.primary),
                          const SizedBox(width: 12),
                          Text(
                            vTexts.rightsOpen,
                            style: TextStyle(color: vScheme.primary, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (last case final PayslipFacts vLast
                    when vLast.grossCents != null || vLast.taxableCents != null) ...[
                  const SizedBox(height: 8),
                  FigureRow(
                    key: const Key('job-figures'),
                    figures: [
                      if (vLast.grossCents != null)
                        Figure(label: vTexts.jobGross, value: money(vLast.grossCents!)),
                      if (vLast.taxableCents != null)
                        Figure(label: vTexts.jobTaxable, value: money(vLast.taxableCents!)),
                      if (vLast.employerCostCents != null)
                        Figure(
                          label: vTexts.jobEmployerCost,
                          value: money(vLast.employerCostCents!),
                        ),
                    ],
                  ),
                ],
              ],
            ),
            if (onEdit != null)
              Positioned(
                top: -8,
                right: -8,
                child: IconButton(
                  key: const Key('job-edit'),
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: vTexts.jobEditTitle,
                  onPressed: onEdit,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
