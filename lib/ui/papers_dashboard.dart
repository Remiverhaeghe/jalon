import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/papers_dashboard.dart';
import '../state/energy_cheque_store.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';

/// Quatre pastilles chiffrées en tête des papiers : manquants, à-faire, factures à vérifier,
/// chèques énergie à suivre. Vert à zéro, orange sinon ; le nom se lit en appuyant.
class PapersDashboard extends StatelessWidget {
  const PapersDashboard({
    super.key,
    required this.papers,
    required this.settings,
    required this.folderIds,
  });

  final PapersController papers;
  final SettingsController? settings;
  final Set<String> folderIds;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vCounts = dashboardCounts(
      pPapers: [for (final vId in folderIds) ...papers.papersFor(vId)],
      pBook: settings?.chequeBook ?? const ChequeBook(),
      pMissing: folderIds.fold(0, (pSum, pId) => pSum + papers.missingFor(pId).length),
      pTodos: folderIds.fold(0, (pSum, pId) => pSum + papers.todosFor(pId).length),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        children: [
          _dot(pContext, 'missing', Icons.report_gmailerrorred_outlined, vCounts.missing,
              vTexts.dashboardMissing),
          _dot(pContext, 'todos', Icons.checklist_outlined, vCounts.todos, vTexts.dashboardTodos),
          _dot(pContext, 'bills', Icons.verified_outlined, vCounts.billsToCheck,
              vTexts.dashboardBills),
          _dot(pContext, 'cheques', Icons.bolt_outlined, vCounts.chequesOpen,
              vTexts.dashboardCheques),
        ],
      ),
    );
  }

  Widget _dot(BuildContext pContext, String pKey, IconData pIcon, int pCount, String pLabel) {
    final vColor = pCount == 0 ? Colors.green : Colors.orange;

    return Tooltip(
      message: pLabel,
      triggerMode: TooltipTriggerMode.tap,
      child: Chip(
        key: Key('dashboard-$pKey'),
        avatar: Icon(pIcon, size: 18, color: vColor),
        label: Text(pCount == 0 ? '✓' : '$pCount'),
        side: BorderSide(color: vColor),
      ),
    );
  }
}
