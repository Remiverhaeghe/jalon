import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/payslip_job.dart';
import '../logic/payslips.dart';
import 'figure_row.dart';

/// Le poste lu sur les bulletins : employeur, emploi, statut, position, coefficient, convention et
/// ancienneté, avec les chiffres du dernier bulletin (brut, net imposable, coût pour l'employeur).
class JobCard extends StatelessWidget {
  const JobCard({super.key, required this.job, required this.last, required this.now});

  final JobFacts job;

  /// Le dernier bulletin de la personne, pour ses chiffres ; null s'il n'en reste pas.
  final PayslipFacts? last;
  final DateTime now;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vScheme = Theme.of(pContext).colorScheme;
    final vMonths = job.seniorityMonths(now);
    String money(int pCents) =>
        formatMoney(pCents, pLanguage: Localizations.localeOf(pContext).languageCode);
    Widget row(IconData pIcon, String? pText, String pKey) => pText == null
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              key: Key(pKey),
              children: [
                Icon(pIcon, size: 20, color: vScheme.primary),
                const SizedBox(width: 12),
                Expanded(child: Text(pText)),
              ],
            ),
          );
    final vGrade = [
      if (job.status != null) job.status!,
      if (job.position != null) vTexts.jobPosition(job.position!),
      if (job.coefficient != null) vTexts.jobCoefficient(job.coefficient!),
    ].join(' · ');

    return Card(
      key: const Key('job-card'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            row(Icons.business_outlined, job.employer, 'job-employer'),
            row(Icons.work_outline, job.title, 'job-title'),
            row(Icons.badge_outlined, vGrade.isEmpty ? null : vGrade, 'job-grade'),
            row(Icons.menu_book_outlined, job.convention, 'job-convention'),
            row(
              Icons.hourglass_bottom,
              vMonths == null ? null : vTexts.jobSeniority(vMonths ~/ 12, vMonths % 12),
              'job-seniority',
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
                    Figure(label: vTexts.jobEmployerCost, value: money(vLast.employerCostCents!)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
