import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/payslip_job.dart';
import '../state/job_store.dart';
import '../state/settings_controller.dart';

/// La date écrite « jj/mm/aaaa » ; null quand elle ne se lit pas ou n'existe pas.
DateTime? parseJobDate(String pText) {
  final vMatch = RegExp(r'^\s*(\d{1,2})/(\d{1,2})/(\d{4})\s*$').firstMatch(pText);
  if (vMatch == null) {
    return null;
  }
  final vDay = int.parse(vMatch.group(1)!);
  final vMonth = int.parse(vMatch.group(2)!);
  final vYear = int.parse(vMatch.group(3)!);
  final vDate = DateTime(vYear, vMonth, vDay);

  return vDate.day == vDay && vDate.month == vMonth && vYear >= 1950 ? vDate : null;
}

String _write(DateTime? pDate) => pDate == null
    ? ''
    : '${pDate.day.toString().padLeft(2, '0')}/${pDate.month.toString().padLeft(2, '0')}/${pDate.year}';

/// Corrige ou complète à la main le poste lu sur les papiers : employeur, emploi, convention,
/// coefficient ou groupe, date d'entrée. Un champ vide reste vide ; le poste corrigé prend la date
/// du jour, si bien qu'il passe avant ce qui est lu plus tôt.
Future<void> showJobEdit(
  BuildContext pContext,
  SettingsController pSettings,
  String pOwnerId,
  JobFacts pJob, {
  required DateTime pNow,
}) async {
  final vTexts = AppLocalizations.of(pContext);
  final vEmployer = TextEditingController(text: pJob.employer ?? '');
  final vTitle = TextEditingController(text: pJob.title ?? '');
  final vConvention = TextEditingController(text: pJob.convention ?? '');
  final vCoefficient = TextEditingController(text: pJob.coefficient ?? '');
  final vEntered = TextEditingController(text: _write(pJob.enteredOn));
  var vError = false;

  final vSaved = await showDialog<bool>(
    context: pContext,
    builder: (pDialog) => StatefulBuilder(
      builder: (pBuilder, pSetState) => AlertDialog(
        title: Text(vTexts.jobEditTitle),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const Key('job-edit-employer'),
                controller: vEmployer,
                decoration: InputDecoration(
                  icon: const Icon(Icons.business_outlined),
                  labelText: vTexts.jobWhatEmployer,
                ),
              ),
              TextField(
                key: const Key('job-edit-title'),
                controller: vTitle,
                decoration: InputDecoration(
                  icon: const Icon(Icons.work_outline),
                  labelText: vTexts.jobWhatTitle,
                ),
              ),
              TextField(
                key: const Key('job-edit-convention'),
                controller: vConvention,
                decoration: InputDecoration(
                  icon: const Icon(Icons.gavel_outlined),
                  labelText: vTexts.jobWhatConvention,
                ),
              ),
              TextField(
                key: const Key('job-edit-coefficient'),
                controller: vCoefficient,
                decoration: InputDecoration(
                  icon: const Icon(Icons.badge_outlined),
                  labelText: vTexts.jobEditLevel,
                ),
              ),
              TextField(
                key: const Key('job-edit-entered'),
                controller: vEntered,
                keyboardType: TextInputType.datetime,
                decoration: InputDecoration(
                  icon: const Icon(Icons.event_outlined),
                  labelText: vTexts.jobEditEntered,
                  errorText: vError ? vTexts.jobEditDateError : null,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(pDialog).pop(false), child: Text(vTexts.cancel)),
          FilledButton(
            key: const Key('job-edit-save'),
            onPressed: () {
              final vDate = parseJobDate(vEntered.text);
              if (vEntered.text.trim().isNotEmpty && vDate == null) {
                pSetState(() => vError = true);

                return;
              }
              Navigator.of(pDialog).pop(true);
            },
            child: Text(vTexts.save),
          ),
        ],
      ),
    ),
  );
  if (vSaved == true) {
    String? text(TextEditingController pController) =>
        pController.text.trim().isEmpty ? null : pController.text.trim();
    await pSettings.setJob(
      pOwnerId,
      JobFacts(
        asOf: DateTime(pNow.year, pNow.month),
        employer: text(vEmployer),
        title: text(vTitle),
        status: pJob.status,
        position: pJob.position,
        coefficient: text(vCoefficient),
        convention: text(vConvention),
        enteredOn: parseJobDate(vEntered.text),
      ),
    );
  }
  for (final vController in [vEmployer, vTitle, vConvention, vCoefficient, vEntered]) {
    vController.dispose();
  }
}
