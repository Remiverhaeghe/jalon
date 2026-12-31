import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/money_overview.dart';
import '../logic/net_worth.dart';
import '../logic/profiles.dart';
import '../logic/year_costs.dart';
import '../state/holding_costs_store.dart';
import '../state/holdings_store.dart';
import '../state/job_store.dart';
import '../state/loans_store.dart';
import '../state/money_overview_store.dart';
import '../state/papers_controller.dart';
import '../state/placement_store.dart';
import '../state/settings_controller.dart';
import '../storage/pc_bridge_store.dart';
import 'advances_screen.dart';
import 'holdings_screen.dart';
import 'job_overview_card.dart';
import 'loans_screen.dart';
import '../net/quote_link_default.dart';
import 'placement_screen.dart';
import 'real_worth_screen.dart';
import 'theme.dart';
import 'year_costs_screen.dart';

Color _lightColor(BuildContext pContext, MoneyLight pLight) => switch (pLight) {
  MoneyLight.good => Colors.green.shade400,
  MoneyLight.watch => Colors.amber.shade600,
  MoneyLight.bad => Theme.of(pContext).colorScheme.error,
};

/// Anneau du haut : la part de l'objectif atteinte, ou l'anneau plein quand il n'y a pas d'objectif.
class _RingPainter extends CustomPainter {
  const _RingPainter({required this.progress, required this.color, required this.track});

  final double progress;
  final Color color;
  final Color track;

  @override
  void paint(Canvas pCanvas, Size pSize) {
    const vStroke = 14.0;
    final vRect = Rect.fromCircle(
      center: pSize.center(Offset.zero),
      radius: (pSize.shortestSide - vStroke) / 2,
    );
    final vPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = vStroke
      ..strokeCap = StrokeCap.round
      ..color = track;
    pCanvas.drawArc(vRect, 0, 2 * math.pi, false, vPaint);
    vPaint.color = color;
    pCanvas.drawArc(vRect, -math.pi / 2, 2 * math.pi * progress.clamp(0.02, 1), false, vPaint);
  }

  @override
  bool shouldRepaint(_RingPainter pOld) =>
      pOld.progress != progress || pOld.color != color || pOld.track != track;
}

/// « Mon argent » : un anneau avec le patrimoine net, puis une grille de tuiles colorées, chacune
/// avec sa pastille d'icône, sa valeur en grand et son feu quand elle en a un.
class MoneyOverviewScreen extends StatelessWidget {
  const MoneyOverviewScreen({
    super.key,
    required this.settings,
    required this.now,
    this.papers,
    this.pcBridge,
  });

  final SettingsController settings;
  final DateTime now;
  final PapersController? papers;
  final PcBridgeStore? pcBridge;

  Widget _hero(
    BuildContext pContext,
    AppLocalizations pTexts,
    MoneyOverview pOne,
    String Function(int) pMoney,
    VoidCallback pOnTap,
  ) {
    final vColors = Theme.of(pContext).extension<JalonColors>() ?? JalonColors.night;
    final vLight = _lightColor(pContext, pOne.overall);
    // Sans objectif, l'anneau est plein tant que le patrimoine net est positif, vide sinon
    final vProgress = pOne.goalCents > 0
        ? goalProgress(pOne.netCents, pOne.goalCents)
        : (pOne.netCents > 0 ? 1.0 : 0.0);
    final vOwe = pOne.debtCents + pOne.heldCents;
    final vHave = pOne.netCents + vOwe;

    return Card(
      key: const Key('money-net'),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: pOnTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
          child: Column(
            children: [
              SizedBox(
                width: 210,
                height: 210,
                child: CustomPaint(
                  painter: _RingPainter(progress: vProgress, color: vLight, track: vColors.track),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              pMoney(pOne.netCents),
                              style: Theme.of(
                                pContext,
                              ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.circle,
                                size: 10,
                                key: Key('money-net-${pOne.netLight.name}'),
                                color: _lightColor(pContext, pOne.netLight),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  pTexts.moneyOverviewSaved,
                                  style: Theme.of(
                                    pContext,
                                  ).textTheme.bodySmall?.copyWith(color: vColors.muted),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                key: const Key('money-overview-headline'),
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.circle, size: 16, color: vLight),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      pOne.pointsToWatch == 0
                          ? pTexts.moneyOverviewAllGood
                          : pTexts.moneyOverviewPoints(pOne.pointsToWatch),
                      style: Theme.of(pContext).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                key: const Key('money-have-owe'),
                alignment: WrapAlignment.center,
                spacing: 20,
                runSpacing: 6,
                children: [
                  _amountChip(
                    pContext,
                    Icons.savings_outlined,
                    pTexts.moneyOverviewHave(pMoney(vHave)),
                  ),
                  _amountChip(
                    pContext,
                    Icons.credit_card_outlined,
                    pTexts.moneyOverviewOwe(pMoney(vOwe)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Une pastille d'icône et son montant, sous l'anneau : ce qu'on a, ce qu'on doit.
  Widget _amountChip(BuildContext pContext, IconData pIcon, String pText) {
    final vColors = Theme.of(pContext).extension<JalonColors>() ?? JalonColors.night;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(pIcon, size: 18, color: vColors.muted),
        const SizedBox(width: 6),
        Text(pText, style: Theme.of(pContext).textTheme.bodyMedium),
      ],
    );
  }

  Widget _tile(
    BuildContext pContext, {
    required Key pKey,
    required MoneyLight? pLight,
    required IconData pIcon,
    required Color pColor,
    required String pTitle,
    required String pValue,
    VoidCallback? pOnTap,
  }) {
    final vColors = Theme.of(pContext).extension<JalonColors>() ?? JalonColors.night;

    return Card(
      key: pKey,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: pOnTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 124),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: pColor.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(pIcon, color: pColor, size: 22),
                    ),
                    const Spacer(),
                    if (pLight != null)
                      Icon(
                        Icons.circle,
                        size: 16,
                        key: Key('${(pKey as ValueKey<String>).value}-${pLight.name}'),
                        color: _lightColor(pContext, pLight),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  pValue,
                  style: Theme.of(
                    pContext,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  pTitle,
                  style: Theme.of(pContext).textTheme.bodySmall?.copyWith(color: vColors.muted),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vColors = Theme.of(pContext).extension<JalonColors>() ?? JalonColors.night;

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.moneyOverviewTitle)),
      body: ListenableBuilder(
        listenable: settings,
        builder: (pContext, _) {
          final vOne = settings.moneyOverviewAt(now);
          String vMoney(int pCents) => formatMoney(pCents, pLanguage: vLanguage);
          void open(Widget Function() pBuilder) =>
              Navigator.of(pContext).push(MaterialPageRoute<void>(builder: (_) => pBuilder()));
          final vCosts = yearCosts(
            pLoans: settings.loans,
            pHoldings: settings.holdings,
            pCosts: settings.holdingCosts,
            pBankCents: 0,
            pYear: now.year,
          );
          final vTiles = <Widget>[
            _tile(
              pContext,
              pKey: const Key('money-cap'),
              pLight: vOne.capLight,
              pIcon: Icons.speed,
              pColor: vColors.subscription,
              pTitle: vTexts.moneyOverviewCap,
              pValue: vOne.cap == null
                  ? vTexts.moneyOverviewNoCap
                  : vTexts.monthCapPerDay(vMoney(vOne.cap!.perDayCents)),
            ),
            if (vOne.goalCents > 0)
              _tile(
                pContext,
                pKey: const Key('money-goal'),
                pLight: vOne.goalLight,
                pIcon: Icons.flag_outlined,
                pColor: vColors.warranty,
                pTitle: vTexts.holdingsGoalOf(vMoney(vOne.goalCents)),
                pValue: '${(goalProgress(vOne.netCents, vOne.goalCents) * 100).round()} %',
                pOnTap: () => open(() => HoldingsScreen(settings: settings, now: now)),
              ),
            _tile(
              pContext,
              pKey: const Key('money-placement'),
              pLight: null,
              pIcon: Icons.savings_outlined,
              pColor: vColors.upkeep,
              pTitle: vTexts.placementOpen,
              pValue:
                  '${vTexts.placementLivretA} ${(settings.placementRates.first.rateBp / 100).toStringAsFixed(2)} %',
              pOnTap: () => open(() => PlacementScreen(settings: settings, papers: papers)),
            ),
            _tile(
              pContext,
              pKey: const Key('money-real'),
              pLight: null,
              pIcon: Icons.balance_outlined,
              pColor: vColors.warranty,
              pTitle: vTexts.realWorthTitle,
              pValue: vTexts.realWorthTile,
              pOnTap: () => open(
                () => RealWorthScreen(settings: settings, now: now, quotes: openQuoteLink()),
              ),
            ),
            _tile(
              pContext,
              pKey: const Key('money-costs'),
              pLight: null,
              pIcon: Icons.receipt_long_outlined,
              pColor: vColors.subscription,
              pTitle: vTexts.yearCostsTile,
              pValue: vMoney(vCosts.totalCents),
              pOnTap: () =>
                  open(() => YearCostsScreen(settings: settings, now: now, papers: papers)),
            ),
            _tile(
              pContext,
              pKey: const Key('money-debt'),
              pLight: null,
              pIcon: Icons.credit_card_outlined,
              pColor: Theme.of(pContext).colorScheme.error,
              pTitle: vTexts.moneyOverviewDebt,
              pValue: vMoney(vOne.debtCents),
              pOnTap: () => open(() => LoansScreen(settings: settings, now: now)),
            ),
            if (vOne.heldCents > 0)
              _tile(
                pContext,
                pKey: const Key('money-held'),
                pLight: null,
                pIcon: Icons.volunteer_activism_outlined,
                pColor: vColors.upkeep,
                pTitle: vTexts.moneyOverviewHeld,
                pValue: vMoney(vOne.heldCents),
                pOnTap: () => open(() => AdvancesScreen(settings: settings, now: now)),
              ),
          ];

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _hero(
                pContext,
                vTexts,
                vOne,
                vMoney,
                () => open(() => HoldingsScreen(settings: settings, now: now)),
              ),
              const SizedBox(height: 12),
              JobOverviewCard(
                settings: settings,
                ownerId: ownerForNew(settings.profileView),
                slips: inView(settings.payslips, settings.profileView, (pSlip) => pSlip.ownerId),
                now: now,
                job: settings.jobOf(ownerForNew(settings.profileView)),
                papers: papers,
                pcBridge: pcBridge,
              ),
              LayoutBuilder(
                builder: (pContext, pBox) {
                  final vWidth = pBox.maxWidth >= 340 ? (pBox.maxWidth - 12) / 2 : pBox.maxWidth;

                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [for (final vTile in vTiles) SizedBox(width: vWidth, child: vTile)],
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
