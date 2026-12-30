import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/energy_cheque.dart';
import '../logic/income_proofs.dart';
import '../logic/money.dart';
import '../logic/papers.dart';
import '../logic/payslip_proofs.dart';
import '../logic/profiles.dart';
import '../logic/year_summary.dart';
import '../state/energy_cheque_store.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';
import 'year_income_section.dart';

/// Résumé d'une année : papiers gardés, net perçu, chèques énergie reçus, factures contrôlées.
class YearSummaryScreen extends StatefulWidget {
  const YearSummaryScreen({
    super.key,
    required this.papers,
    required this.settings,
    required this.folderIds,
    required this.now,
  });

  final PapersController papers;
  final SettingsController? settings;
  final Set<String> folderIds;
  final DateTime now;

  @override
  State<YearSummaryScreen> createState() => _YearSummaryScreenState();
}

class _YearSummaryScreenState extends State<YearSummaryScreen> {
  late int _year = widget.now.year;

  /// Les papiers de la personne montrée seulement : un dossier de prêt ne mélange pas deux personnes.
  List<Paper> _ownerPapers() {
    final vOwner = ownerForNew(widget.settings!.profileView);

    return [
      for (final vFolder in widget.papers.foldersOfView(widget.settings!.profileView))
        if (vFolder.ownerId == vOwner && widget.folderIds.contains(vFolder.id))
          ...widget.papers.papersFor(vFolder.id),
    ];
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vSummary = summarizeYear(
      pYear: _year,
      pPapers: [for (final vId in widget.folderIds) ...widget.papers.papersFor(vId)],
      pPayslips: widget.settings?.payslips ?? const [],
      pBook: widget.settings?.chequeBook ?? const ChequeBook(),
    );
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);

    return Scaffold(
      appBar: AppBar(
        title: Text(vTexts.yearSummaryTitle(_year)),
        actions: [
          IconButton(
            key: const Key('year-before'),
            icon: const Icon(Icons.skip_previous),
            onPressed: () => setState(() => _year--),
          ),
          IconButton(
            key: const Key('year-after'),
            icon: const Icon(Icons.skip_next),
            onPressed: _year >= widget.now.year ? null : () => setState(() => _year++),
          ),
        ],
      ),
      body: ListView(
        children: [
          if (widget.settings != null)
            YearIncomeSection(
              settings: widget.settings!,
              year: _year,
              proofs: widget.papers.proofs,
              papers: widget.papers,
              payslipPapers: payslipProofsOfYear(_ownerPapers(), _year),
              proofPapers: incomeProofPapers(_ownerPapers(), widget.now),
            ),
          ListTile(
            key: const Key('summary-papers'),
            leading: const Icon(Icons.folder_copy_outlined),
            title: Text(vTexts.yearSummaryPapers),
            trailing: Text('${vSummary.paperCount}'),
          ),
          ListTile(
            key: const Key('summary-net'),
            leading: const Icon(Icons.payments_outlined),
            title: Text(vTexts.yearSummaryNet(vSummary.payslipCount)),
            trailing: Text(money(vSummary.netCents)),
          ),
          ListTile(
            key: const Key('summary-cheques'),
            leading: const Icon(Icons.bolt_outlined),
            title: Text(vTexts.yearSummaryCheques),
            trailing: Text(money(vSummary.chequeCents)),
          ),
          ListTile(
            key: const Key('summary-bills'),
            leading: Icon(
              vSummary.billsToCheck == 0 ? Icons.verified_outlined : Icons.warning_amber_outlined,
              color: vSummary.billsToCheck == 0 ? Colors.green : Colors.orange,
            ),
            title: Text(vTexts.yearSummaryBills),
            trailing: Text('${vSummary.billCount - vSummary.billsToCheck} / ${vSummary.billCount}'),
          ),
        ],
      ),
    );
  }
}
