import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/convention_minimum.dart';
import '../logic/job_offers.dart';
import '../logic/job_overview.dart';
import '../logic/money.dart';
import '../logic/offer_compare.dart';
import '../logic/offer_reader.dart';
import '../logic/payslip_job.dart';
import '../state/job_offers_store.dart';
import '../state/settings_controller.dart';
import '../storage/file_sharer.dart';
import '../storage/proof_store.dart';
import 'offer_import_card.dart';
import 'offer_share.dart';
import 'stat_tile.dart';

/// « Et si j'allais ailleurs ? » : une offre saisie en brut annuel, comparée au salaire d'aujourd'hui
/// à temps plein, avec le net estimé et la place par rapport au minimum de la convention.
class OfferCompareScreen extends StatefulWidget {
  const OfferCompareScreen({
    super.key,
    required this.overview,
    required this.now,
    this.job,
    this.currentLeaveDays,
    this.settings,
    this.ownerId = '',
    this.sharer = const SystemFileSharer(),
    this.proofs,
  });

  final JobOverview overview;
  final DateTime now;
  final JobFacts? job;

  /// Jours de congés par an d'aujourd'hui, pour les comparer à ceux de l'offre.
  final int? currentLeaveDays;

  /// Réglages où garder les offres, et personne à qui elles appartiennent ; sans réglages, rien ne
  /// se garde.
  final SettingsController? settings;
  final String ownerId;
  final FileSharer sharer;

  /// Pour lire une proposition d'embauche (PDF ou photo) ; sans lui, pas d'import.
  final ProofStore? proofs;

  @override
  State<OfferCompareScreen> createState() => _OfferCompareScreenState();
}

class _OfferCompareScreenState extends State<OfferCompareScreen> {
  final _annual = TextEditingController();
  final _benefits = TextEditingController();
  final _currentBenefits = TextEditingController();
  final _leave = TextEditingController();
  late final _tax = TextEditingController(
    text: widget.overview.taxRatePermille == null
        ? ''
        : (widget.overview.taxRatePermille! / 10).toStringAsFixed(1).replaceAll('.', ','),
  );
  final _name = TextEditingController();
  int _months = 12;
  late int _percent = widget.overview.activityPercent;

  @override
  void dispose() {
    _annual.dispose();
    _benefits.dispose();
    _currentBenefits.dispose();
    _leave.dispose();
    _tax.dispose();
    _name.dispose();
    super.dispose();
  }

  OfferComparison? _compare(JobOffer pOffer, int? pMinimum) => compareOffer(
    pOverview: widget.overview,
    pAnnualGrossCents: pOffer.annualCents,
    pMonths: pOffer.months,
    pActivityPercent: pOffer.percent,
    pMinimumCents: pMinimum,
    pBenefitsCents: pOffer.benefitsCents,
    pCurrentBenefitsCents: parseCents(_currentBenefits.text) ?? 0,
    pLeaveDays: pOffer.leaveDays,
    pCurrentLeaveDays: widget.currentLeaveDays,
    pTaxPermille: _taxPermille(),
  );

  /// Le taux écrit (en %) en pour mille ; null quand le champ est vide ou illisible.
  int? _taxPermille() {
    final vRate = double.tryParse(_tax.text.trim().replaceAll(',', '.'));

    return vRate == null ? null : (vRate * 10).round();
  }

  void _load(JobOffer pOffer) {
    setState(() {
      _annual.text = (pOffer.annualCents / 100).toStringAsFixed(2).replaceAll('.', ',');
      _benefits.text = pOffer.benefitsCents == 0
          ? ''
          : (pOffer.benefitsCents / 100).toStringAsFixed(2).replaceAll('.', ',');
      _leave.text = pOffer.leaveDays?.toString() ?? '';
      _name.text = pOffer.name;
      _months = pOffer.months;
      _percent = pOffer.percent;
    });
  }

  /// Ce que le formulaire contient, pour pouvoir le remettre après un import.
  ({String annual, String leave, int months, int percent}) _snapshot() =>
      (annual: _annual.text, leave: _leave.text, months: _months, percent: _percent);

  void _restore(({String annual, String leave, int months, int percent}) pSaved) {
    setState(() {
      _annual.text = pSaved.annual;
      _leave.text = pSaved.leave;
      _months = pSaved.months;
      _percent = pSaved.percent;
    });
  }

  /// Remplit le formulaire d'après le texte lu d'une proposition ; « Annuler » remet l'état d'avant.
  void _applyOffer(AppLocalizations pTexts, ScaffoldMessengerState pMessenger, String? pText) {
    final vGuess = pText == null ? const OfferGuess() : readOffer(pText);
    if (!mounted) {
      return;
    }
    if (vGuess.isEmpty) {
      pMessenger.showSnackBar(SnackBar(content: Text(pTexts.offerImportNothing)));

      return;
    }
    final vBefore = _snapshot();
    setState(() {
      if (vGuess.annualCents case final int vCents) {
        _annual.text = (vCents / 100).toStringAsFixed(2).replaceAll('.', ',');
      }
      _months = vGuess.months ?? _months;
      _percent = vGuess.percent ?? _percent;
      if (vGuess.leaveDays case final int vDays) {
        _leave.text = '$vDays';
      }
    });
    pMessenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(pTexts.offerImportFilled),
          action: SnackBarAction(label: pTexts.cancel, onPressed: () => _restore(vBefore)),
        ),
      );
  }

  Future<void> _importPdf(AppLocalizations pTexts, ProofStore pStore) async {
    final vMessenger = ScaffoldMessenger.of(context);
    _applyOffer(pTexts, vMessenger, await pStore.readPhoto(ProofSource.pdf));
  }

  Future<void> _importPhoto(AppLocalizations pTexts, ProofStore pStore) async {
    final vMessenger = ScaffoldMessenger.of(context);
    final vSource = await showModalBottomSheet<ProofSource>(
      context: context,
      builder: (pSheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              key: const Key('offer-camera'),
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(pTexts.proofCamera),
              onTap: () => Navigator.of(pSheetContext).pop(ProofSource.camera),
            ),
            ListTile(
              key: const Key('offer-gallery'),
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(pTexts.proofGallery),
              onTap: () => Navigator.of(pSheetContext).pop(ProofSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (vSource == null) {
      return;
    }
    _applyOffer(pTexts, vMessenger, await pStore.readPhoto(vSource));
  }

  Future<void> _keep(int pAnnual) async {
    final vSettings = widget.settings;
    if (vSettings == null) {
      return;
    }
    final vName = _name.text.trim();
    final vAll = vSettings.offersOf(widget.ownerId);
    final vKnown = vAll.where((pOne) => pOne.name == vName);
    await vSettings.saveOffer(
      widget.ownerId,
      JobOffer(
        id: vKnown.isEmpty
            ? 'offer-${widget.now.millisecondsSinceEpoch}-${vAll.length}'
            : vKnown.first.id,
        name: vName.isEmpty ? '${vAll.length + 1}' : vName,
        annualCents: pAnnual,
        months: _months,
        percent: _percent,
        benefitsCents: parseCents(_benefits.text) ?? 0,
        leaveDays: int.tryParse(_leave.text.trim()),
      ),
    );
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    String money(int pCents) =>
        formatMoney(pCents, pLanguage: Localizations.localeOf(pContext).languageCode);
    final vJob = widget.job;
    final vMinimum = vJob == null ? null : syntecMinimum(vJob, null, widget.now)?.dueCents;
    final vAnnual = parseCents(_annual.text);
    final vOffer = vAnnual == null
        ? null
        : compareOffer(
            pOverview: widget.overview,
            pAnnualGrossCents: vAnnual,
            pMonths: _months,
            pActivityPercent: _percent,
            pMinimumCents: vMinimum,
            pBenefitsCents: parseCents(_benefits.text) ?? 0,
            pCurrentBenefitsCents: parseCents(_currentBenefits.text) ?? 0,
            pLeaveDays: int.tryParse(_leave.text.trim()),
            pCurrentLeaveDays: widget.currentLeaveDays,
            pTaxPermille: _taxPermille(),
          );
    String signed(int pCents) => '${pCents >= 0 ? '+' : '−'}${money(pCents.abs())}';
    final vSaved = widget.settings?.offersOf(widget.ownerId) ?? const <JobOffer>[];

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.offerTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.proofs case final ProofStore vStore) ...[
            OfferImportCard(
              onPdf: () => _importPdf(vTexts, vStore),
              onPhoto: () => _importPhoto(vTexts, vStore),
            ),
            const SizedBox(height: 16),
          ],
          TextField(
            key: const Key('offer-annual'),
            controller: _annual,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.travel_explore),
              labelText: vTexts.offerAnnual,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('offer-benefits'),
            controller: _benefits,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.card_giftcard),
              labelText: vTexts.offerBenefits,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('offer-current-benefits'),
            controller: _currentBenefits,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.home_work_outlined),
              labelText: vTexts.offerCurrentBenefits,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('offer-tax'),
            controller: _tax,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.account_balance_outlined),
              labelText: vTexts.offerTax,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('offer-leave'),
            controller: _leave,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.beach_access_outlined),
              labelText: vTexts.offerLeave,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final vMonths in const [12, 13])
                ChoiceChip(
                  key: Key('offer-months-$vMonths'),
                  label: Text(vTexts.offerMonths(vMonths)),
                  selected: _months == vMonths,
                  onSelected: (_) => setState(() => _months = vMonths),
                ),
              for (final vChoice in const [80, 90, 100])
                ChoiceChip(
                  key: Key('offer-percent-$vChoice'),
                  label: Text('$vChoice %'),
                  selected: _percent == vChoice,
                  onSelected: (_) => setState(() => _percent = vChoice),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (vOffer == null)
            Text(
              widget.overview.grossCents == null ? vTexts.simNoData : vTexts.offerHint,
              key: const Key('offer-hint'),
            )
          else
            LayoutBuilder(
              builder: (pContext, pBox) {
                final vWidth = (pBox.maxWidth - 8) / 2;
                final (vIcon, vColor, vLabel) = switch (vOffer.verdict) {
                  OfferVerdict.above => (Icons.trending_up, Colors.green, vTexts.offerAbove),
                  OfferVerdict.similar => (Icons.drag_handle, Colors.blueGrey, vTexts.offerSimilar),
                  OfferVerdict.below => (Icons.trending_down, Colors.orange, vTexts.offerBelow),
                };

                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    SizedBox(
                      width: pBox.maxWidth,
                      child: StatTile(
                        key: const Key('offer-verdict'),
                        icon: vIcon,
                        color: vColor,
                        value:
                            '${signed(vOffer.diffCents)} (${(vOffer.diffPermille / 10).round()} %)',
                        caption: vLabel,
                      ),
                    ),
                    SizedBox(
                      width: vWidth,
                      child: StatTile(
                        key: const Key('offer-gross'),
                        icon: Icons.payments_outlined,
                        color: Colors.amber,
                        value: money(vOffer.monthlyGrossCents),
                        caption: vTexts.jobGross,
                      ),
                    ),
                    if (vOffer.monthlyNetCents != null)
                      SizedBox(
                        width: vWidth,
                        child: StatTile(
                          key: const Key('offer-net'),
                          icon: Icons.account_balance_wallet_outlined,
                          color: Colors.green,
                          value: money(vOffer.monthlyNetCents!),
                          caption: vTexts.simNet,
                        ),
                      ),
                    SizedBox(
                      width: vWidth,
                      child: StatTile(
                        key: const Key('offer-fulltime'),
                        icon: Icons.all_inclusive,
                        color: Colors.indigo,
                        value: money(vOffer.fullTimeMonthlyCents),
                        caption: vTexts.offerFullTime,
                      ),
                    ),
                    if (vOffer.totalDiffCents != null)
                      SizedBox(
                        width: vWidth,
                        child: StatTile(
                          key: const Key('offer-total'),
                          icon: Icons.savings_outlined,
                          color: vOffer.totalDiffCents! >= 0 ? Colors.green : Colors.orange,
                          value: signed(vOffer.totalDiffCents!),
                          caption: vTexts.offerTotal,
                        ),
                      ),
                    if (vOffer.leaveDiffDays != null)
                      SizedBox(
                        width: vWidth,
                        child: StatTile(
                          key: const Key('offer-leave-diff'),
                          icon: Icons.beach_access_outlined,
                          color: vOffer.leaveDiffDays! >= 0 ? Colors.blue : Colors.orange,
                          value:
                              '${vOffer.leaveDiffDays! >= 0 ? '+' : '−'}'
                              '${vOffer.leaveDiffDays!.abs()}',
                          caption: vTexts.offerLeaveDiff,
                        ),
                      ),
                    if (vOffer.aboveMinimum != null)
                      SizedBox(
                        width: vWidth,
                        child: StatTile(
                          key: const Key('offer-minimum'),
                          icon: vOffer.aboveMinimum!
                              ? Icons.check_circle_outline
                              : Icons.warning_amber_rounded,
                          color: vOffer.aboveMinimum! ? Colors.green : Colors.orange,
                          value: money(vMinimum!),
                          caption: vTexts.simMinimum,
                        ),
                      ),
                    if (vOffer.yearTotalDiffCents != null)
                      SizedBox(
                        width: vWidth,
                        child: StatTile(
                          key: const Key('offer-year'),
                          icon: Icons.calendar_month_outlined,
                          color: vOffer.yearTotalDiffCents! >= 0 ? Colors.green : Colors.orange,
                          value: signed(vOffer.yearTotalDiffCents!),
                          caption: vTexts.offerYear,
                        ),
                      ),
                    if (vOffer.leaveValueCents != null && vOffer.leaveValueCents != 0)
                      SizedBox(
                        width: vWidth,
                        child: StatTile(
                          key: const Key('offer-leave-value'),
                          icon: Icons.volunteer_activism_outlined,
                          color: vOffer.leaveValueCents! >= 0 ? Colors.blue : Colors.orange,
                          value: signed(vOffer.leaveValueCents!),
                          caption: vTexts.offerLeaveValue,
                        ),
                      ),
                    SizedBox(
                      width: vWidth,
                      child: StatTile(
                        key: const Key('offer-hourly'),
                        icon: Icons.schedule_outlined,
                        color: Colors.teal,
                        value: money(vOffer.hourlyCents),
                        caption: vTexts.offerHourly,
                      ),
                    ),
                  ],
                );
              },
            ),
          if (vOffer != null && widget.settings != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('offer-name'),
                    controller: _name,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.label_outline),
                      labelText: vTexts.offerName,
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('offer-keep'),
                  icon: const Icon(Icons.bookmark_add_outlined),
                  tooltip: vTexts.offerKeep,
                  onPressed: () => _keep(vAnnual!),
                ),
              ],
            ),
          ],
          for (final vOne in vSaved)
            Builder(
              builder: (pContext) {
                final vResult = _compare(vOne, vMinimum);

                return ListTile(
                  key: Key('offer-saved-${vOne.id}'),
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    vResult == null || vResult.diffCents >= 0
                        ? Icons.trending_up
                        : Icons.trending_down,
                    color: vResult == null || vResult.diffCents >= 0 ? Colors.green : Colors.orange,
                  ),
                  title: Text(vOne.name),
                  subtitle: vResult == null
                      ? null
                      : Text(
                          vResult.totalDiffCents != null
                              ? '${signed(vResult.diffCents)} · ${vTexts.offerTotal} '
                                    '${signed(vResult.totalDiffCents!)}'
                              : signed(vResult.diffCents),
                        ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        key: Key('offer-share-${vOne.id}'),
                        icon: const Icon(Icons.ios_share),
                        onPressed: () => shareOffer(
                          pContext,
                          pOffer: vOne,
                          pResult: vResult,
                          pSharer: widget.sharer,
                        ),
                      ),
                      IconButton(
                        key: Key('offer-remove-${vOne.id}'),
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          await widget.settings!.removeOffer(widget.ownerId, vOne.id);
                          if (mounted) {
                            setState(() {});
                          }
                        },
                      ),
                    ],
                  ),
                  onTap: () => _load(vOne),
                );
              },
            ),
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(vTexts.offerNote, style: Theme.of(pContext).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}
