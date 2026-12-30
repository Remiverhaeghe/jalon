import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/convention_minimum.dart';
import '../logic/job_overview.dart';
import '../logic/money.dart';
import '../logic/offer_compare.dart';
import '../logic/payslip_job.dart';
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
  });

  final JobOverview overview;
  final DateTime now;
  final JobFacts? job;

  /// Jours de congés par an d'aujourd'hui, pour les comparer à ceux de l'offre.
  final int? currentLeaveDays;

  @override
  State<OfferCompareScreen> createState() => _OfferCompareScreenState();
}

class _OfferCompareScreenState extends State<OfferCompareScreen> {
  final _annual = TextEditingController();
  final _benefits = TextEditingController();
  final _currentBenefits = TextEditingController();
  final _leave = TextEditingController();
  int _months = 12;
  late int _percent = widget.overview.activityPercent;

  @override
  void dispose() {
    _annual.dispose();
    _benefits.dispose();
    _currentBenefits.dispose();
    _leave.dispose();
    super.dispose();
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
          );
    String signed(int pCents) => '${pCents >= 0 ? '+' : '−'}${money(pCents.abs())}';

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.offerTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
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
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('offer-benefits'),
                  controller: _benefits,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.card_giftcard),
                    labelText: vTexts.offerBenefits,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  key: const Key('offer-current-benefits'),
                  controller: _currentBenefits,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.home_work_outlined),
                    labelText: vTexts.offerCurrentBenefits,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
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
                  ],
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
