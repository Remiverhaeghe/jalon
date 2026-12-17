import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/classeur_import.dart';
import '../state/papers_controller.dart';
import '../storage/file_sharer.dart';
import 'paper_text.dart';

/// Importe le point du Classeur (`echange/jalon-papiers.json` du PC) : montre ce qui serait
/// ajouté, puis note les papiers rangés sur le PC comme papiers en main.
Future<void> importClasseur(
  BuildContext pContext,
  PapersController pPapers,
  TextFilePicker pPickFile,
) async {
  final vTexts = AppLocalizations.of(pContext);
  final vMessenger = ScaffoldMessenger.of(pContext);
  final vText = await pPickFile();
  if (vText == null || !pContext.mounted) {
    return;
  }
  final vExchange = ClasseurExchange.parse(vText);
  if (vExchange == null) {
    // Un document choisi ici au lieu du fichier du Classeur : dire où l'importer
    vMessenger.showSnackBar(
      SnackBar(
        content: Text(
          vText.trimLeft().startsWith('%PDF') ? vTexts.classeurIsDocument : vTexts.classeurInvalid,
        ),
      ),
    );

    return;
  }
  final vPlan = planClasseurImport(
    vExchange,
    pPapers.folders,
    pPapers.data.papers,
    pPapers.idMaker(),
  );
  final vConfirmed = await showDialog<bool>(
    context: pContext,
    builder: (pDialog) => AlertDialog(
      title: Text(vTexts.classeurTitle),
      content: SingleChildScrollView(child: _PlanSummary(plan: vPlan)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(pDialog, false),
          child: Text(vTexts.papersCancel),
        ),
        if (vPlan.added.isNotEmpty)
          FilledButton(
            key: const Key('classeur-confirm'),
            onPressed: () => Navigator.pop(pDialog, true),
            child: Text(vTexts.classeurConfirm(vPlan.added.length)),
          ),
      ],
    ),
  );
  if (vConfirmed != true) {
    return;
  }
  await pPapers.addPapers(vPlan.added);
  vMessenger.showSnackBar(SnackBar(content: Text(vTexts.classeurDone(vPlan.added.length))));
}

class _PlanSummary extends StatelessWidget {
  const _PlanSummary({required this.plan});

  final ClasseurImport plan;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLocale = Localizations.localeOf(pContext).languageCode;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (plan.isEmpty) Text(vTexts.classeurNothing),
        if (plan.added.isNotEmpty)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.add_task),
            title: Text(vTexts.classeurAdded(plan.added.length)),
          ),
        if (plan.alreadyHeld > 0)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.done_all),
            title: Text(vTexts.classeurHeld(plan.alreadyHeld)),
          ),
        if (plan.unknownPeople.isNotEmpty)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.person_off_outlined),
            title: Text(vTexts.classeurUnknown(plan.unknownPeople.join(', '))),
          ),
        if (plan.missing.isNotEmpty) ...[
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.report_outlined),
            title: Text(vTexts.classeurMissing(plan.missing.length)),
          ),
          for (final vMissing in plan.missing.take(8))
            Text(
              '${vMissing.person} · ${paperKindLabel(vTexts, vMissing.kind)} · '
              '${periodText(vLocale, vMissing.period, vMissing.kind.cadence)}',
            ),
        ],
      ],
    );
  }
}
