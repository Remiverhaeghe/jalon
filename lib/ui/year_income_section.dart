import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/papers.dart';
import '../logic/payslips.dart';
import '../logic/profiles.dart';
import '../logic/year_income.dart';
import '../state/papers_controller.dart';
import '../state/proof_archive.dart';
import '../state/settings_controller.dart';
import '../state/tax_history_store.dart';
import '../storage/file_sharer.dart';
import '../storage/pdf_merge.dart';
import '../storage/proof_store.dart';
import 'year_income_share.dart';

/// Les bulletins de l'année en un coup d'œil : un feu par mois, puis le net imposable, l'impôt
/// prélevé, sa projection et l'écart avec l'avis d'impôt.
class YearIncomeSection extends StatelessWidget {
  const YearIncomeSection({
    super.key,
    required this.settings,
    required this.year,
    this.sharer = const SystemFileSharer(),
    this.proofs,
    this.payslipPapers = const [],
    this.proofPapers = const [],
    this.papers,
  });

  final SettingsController settings;
  final int year;
  final FileSharer sharer;

  /// Fichiers gardés et bulletins de l'année qui en ont un, pour les réunir en un seul PDF.
  final ProofStore? proofs;
  final List<Paper> payslipPapers;

  /// Contrat, dernier avis et trois derniers bulletins, pour un dossier de prêt ou de location.
  final List<Paper> proofPapers;

  /// Pour ranger le PDF réuni en archive de l'année.
  final PapersController? papers;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vOwner = ownerForNew(settings.profileView);
    final vSlips = [
      for (final vSlip in settings.payslips)
        if (vSlip.ownerId == vOwner) vSlip,
    ];
    if (vSlips.isEmpty) {
      return const SizedBox.shrink();
    }
    final vLights = monthLights(
      year,
      vSlips,
      analyzePayslips(
        vSlips,
        pAnnualLeaveCenti: settings.payslipLeaveCenti,
        pMinimumBaseCents: settings.payslipMinimumBase,
      ),
    );
    final vIncome = yearIncome(year, vSlips, settings.taxNotices);
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);
    final vSettlement = vIncome?.settlementCents;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            key: const Key('year-lights'),
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var vIndex = 0; vIndex < 12; vIndex++)
                Tooltip(
                  message: DateFormat.MMMM(vLanguage).format(DateTime(year, vIndex + 1)),
                  child: CircleAvatar(
                    key: Key('year-light-$vIndex'),
                    radius: 13,
                    backgroundColor: _color(vLights[vIndex]),
                    child: Text(
                      '${vIndex + 1}',
                      style: const TextStyle(fontSize: 11, color: Colors.white),
                    ),
                  ),
                ),
            ],
          ),
          if (vIncome != null) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (vIncome.taxableCents != null)
                  _tile(
                    pContext,
                    'year-taxable',
                    Icons.account_balance_wallet_outlined,
                    Colors.indigo,
                    vTexts.yearIncomeTaxable,
                    money(vIncome.taxableCents!),
                  ),
                _tile(
                  pContext,
                  'year-withheld',
                  Icons.receipt_long_outlined,
                  Colors.teal,
                  vTexts.yearIncomeWithheld,
                  money(vIncome.projectedWithheldCents ?? vIncome.withheldCents),
                ),
                if (vIncome.bonusCents > 0)
                  _tile(
                    pContext,
                    'year-bonus',
                    Icons.card_giftcard,
                    Colors.amber.shade800,
                    vTexts.yearIncomeBonus,
                    money(vIncome.bonusCents),
                  ),
                if (vIncome.previousTaxCents != null)
                  _tile(
                    pContext,
                    'year-previous',
                    Icons.history,
                    Colors.blueGrey,
                    vTexts.yearIncomePrevious,
                    money(vIncome.previousTaxCents!),
                  ),
                if (vSettlement != null)
                  _tile(
                    pContext,
                    'year-settlement',
                    vSettlement >= 0 ? Icons.sentiment_satisfied_alt : Icons.priority_high,
                    vSettlement >= 0 ? Colors.green : Colors.orange,
                    vSettlement >= 0 ? vTexts.yearIncomeOver : vTexts.yearIncomeDue,
                    money(vSettlement.abs()),
                  ),
              ],
            ),
            Wrap(
              spacing: 8,
              children: [
                TextButton.icon(
                  key: const Key('year-income-share'),
                  icon: const Icon(Icons.ios_share),
                  label: Text(vTexts.yearIncomeShare),
                  onPressed: () => shareYearIncome(pContext, pIncome: vIncome, pSharer: sharer),
                ),
                if (proofs != null && payslipPapers.isNotEmpty)
                  TextButton.icon(
                    key: const Key('year-payslips-merge'),
                    icon: const Icon(Icons.folder_zip_outlined),
                    label: Text(vTexts.yearPayslipsMerge(payslipPapers.length)),
                    onPressed: () =>
                        _merge(pContext, payslipPapers, 'jalon-bulletins-originaux-$year.pdf'),
                  ),
                if (proofs != null && proofPapers.isNotEmpty)
                  TextButton.icon(
                    key: const Key('year-proofs-merge'),
                    icon: const Icon(Icons.home_work_outlined),
                    label: Text(vTexts.yearProofsMerge),
                    onPressed: () => _merge(pContext, proofPapers, 'jalon-justificatifs.pdf'),
                  ),
                TextButton.icon(
                  key: const Key('year-payslips-share'),
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: Text(vTexts.yearPayslipsShare),
                  onPressed: () =>
                      shareYearPayslips(pContext, pYear: year, pSlips: vSlips, pSharer: sharer),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// Réunit [pPapers] en un PDF, le range en archive de l'année dans le dossier du premier papier,
  /// puis le partage. Un message dit quand rien n'est lisible.
  Future<void> _merge(BuildContext pContext, List<Paper> pPapers, String pName) async {
    final vTexts = AppLocalizations.of(pContext);
    final vMessenger = ScaffoldMessenger.of(pContext);
    final vFiles = [
      for (final vPaper in pPapers)
        if (await proofs!.read(vPaper.proof!) case final Uint8List vBytes) vBytes,
    ];
    final vMerged = await mergePdfs(vFiles);
    if (vMerged == null) {
      vMessenger.showSnackBar(SnackBar(content: Text(vTexts.yearPayslipsMergeEmpty)));

      return;
    }
    final vArchive = papers;
    if (vArchive != null) {
      final vId = await archiveMergedPdf(
        pPapers: vArchive,
        pFolderId: pPapers.first.folderId,
        pBytes: vMerged,
        pYear: year,
        pNow: vArchive.now,
      );
      if (vId != null) {
        vMessenger.showSnackBar(SnackBar(content: Text(vTexts.yearPayslipsArchived)));
      }
    }
    await sharer.shareBytes(pName, vMerged, pMime: 'application/pdf');
  }

  Color _color(MonthLight pLight) => switch (pLight) {
    MonthLight.ok => Colors.green,
    MonthLight.warn => Colors.orange,
    MonthLight.missing => Colors.grey,
  };

  Widget _tile(
    BuildContext pContext,
    String pKey,
    IconData pIcon,
    Color pColor,
    String pLabel,
    String pValue,
  ) {
    return Container(
      key: Key(pKey),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: pColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(pIcon, color: pColor),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(pValue, style: Theme.of(pContext).textTheme.titleMedium),
              Text(pLabel, style: Theme.of(pContext).textTheme.bodySmall),
            ],
          ),
        ],
      ),
    );
  }
}
