import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/money_overview.dart';
import '../logic/net_worth.dart';
import '../logic/year_costs.dart';
import '../state/holding_costs_store.dart';
import '../state/holdings_store.dart';
import '../state/loans_store.dart';
import '../state/money_overview_store.dart';
import '../state/papers_controller.dart';
import '../state/placement_store.dart';
import '../state/settings_controller.dart';
import 'advances_screen.dart';
import 'holdings_screen.dart';
import 'loans_screen.dart';
import '../net/quote_link_default.dart';
import 'placement_screen.dart';
import 'real_worth_screen.dart';
import 'year_costs_screen.dart';

Color _lightColor(BuildContext pContext, MoneyLight pLight) => switch (pLight) {
  MoneyLight.good => Colors.green.shade400,
  MoneyLight.watch => Colors.amber.shade600,
  MoneyLight.bad => Theme.of(pContext).colorScheme.error,
};

/// « Mon argent » : le cap du mois, le patrimoine net, les crédits restants et l'objectif, chacun
/// avec son feu ; la phrase du haut dit combien de rubriques sont à regarder.
class MoneyOverviewScreen extends StatelessWidget {
  const MoneyOverviewScreen({super.key, required this.settings, required this.now, this.papers});

  final SettingsController settings;
  final DateTime now;
  final PapersController? papers;

  Widget _tile(
    BuildContext pContext, {
    required Key pKey,
    required MoneyLight? pLight,
    required IconData pIcon,
    required String pTitle,
    required String pValue,
    VoidCallback? pOnTap,
  }) => Card(
    child: ListTile(
      key: pKey,
      leading: Icon(pIcon),
      title: Text(pTitle),
      subtitle: Text(pValue, style: Theme.of(pContext).textTheme.titleLarge),
      trailing: pLight == null
          ? null
          : Icon(
              Icons.circle,
              key: Key('${(pKey as ValueKey<String>).value}-${pLight.name}'),
              color: _lightColor(pContext, pLight),
            ),
      onTap: pOnTap,
    ),
  );

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.moneyOverviewTitle)),
      body: ListenableBuilder(
        listenable: settings,
        builder: (pContext, _) {
          final vOne = settings.moneyOverviewAt(now);
          String vMoney(int pCents) => formatMoney(pCents, pLanguage: vLanguage);
          void open(Widget Function() pBuilder) =>
              Navigator.of(pContext).push(MaterialPageRoute<void>(builder: (_) => pBuilder()));

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                key: const Key('money-overview-headline'),
                children: [
                  Icon(Icons.circle, size: 20, color: _lightColor(pContext, vOne.overall)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      vOne.pointsToWatch == 0
                          ? vTexts.moneyOverviewAllGood
                          : vTexts.moneyOverviewPoints(vOne.pointsToWatch),
                      style: Theme.of(pContext).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _tile(
                pContext,
                pKey: const Key('money-cap'),
                pLight: vOne.capLight,
                pIcon: Icons.speed,
                pTitle: vTexts.moneyOverviewCap,
                pValue: vOne.cap == null
                    ? vTexts.moneyOverviewNoCap
                    : vTexts.monthCapPerDay(vMoney(vOne.cap!.perDayCents)),
              ),
              _tile(
                pContext,
                pKey: const Key('money-net'),
                pLight: vOne.netLight,
                pIcon: Icons.account_balance_wallet_outlined,
                pTitle: vTexts.moneyOverviewSaved,
                pValue: vMoney(vOne.netCents),
                pOnTap: () => open(() => HoldingsScreen(settings: settings, now: now)),
              ),
              _tile(
                pContext,
                pKey: const Key('money-placement'),
                pLight: null,
                pIcon: Icons.savings_outlined,
                pTitle: vTexts.placementOpen,
                pValue:
                    '${vTexts.placementLivretA} ${(settings.placementRates.first.rateBp / 100).toStringAsFixed(2)} %',
                pOnTap: () => open(() => PlacementScreen(settings: settings)),
              ),
              _tile(
                pContext,
                pKey: const Key('money-real'),
                pLight: null,
                pIcon: Icons.balance_outlined,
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
                pTitle: vTexts.yearCostsTile,
                pValue: formatMoney(
                  yearCosts(
                    pLoans: settings.loans,
                    pHoldings: settings.holdings,
                    pCosts: settings.holdingCosts,
                    pBankCents: 0,
                    pYear: now.year,
                  ).totalCents,
                  pLanguage: vLanguage,
                ),
                pOnTap: () => open(
                  () => YearCostsScreen(settings: settings, now: now, papers: papers),
                ),
              ),
              _tile(
                pContext,
                pKey: const Key('money-debt'),
                pLight: null,
                pIcon: Icons.credit_card_outlined,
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
                  pTitle: vTexts.moneyOverviewHeld,
                  pValue: vMoney(vOne.heldCents),
                  pOnTap: () => open(() => AdvancesScreen(settings: settings, now: now)),
                ),
              if (vOne.goalCents > 0)
                _tile(
                  pContext,
                  pKey: const Key('money-goal'),
                  pLight: vOne.goalLight,
                  pIcon: Icons.flag_outlined,
                  pTitle: vTexts.holdingsGoalOf(vMoney(vOne.goalCents)),
                  pValue: '${(goalProgress(vOne.netCents, vOne.goalCents) * 100).round()} %',
                  pOnTap: () => open(() => HoldingsScreen(settings: settings, now: now)),
                ),
            ],
          );
        },
      ),
    );
  }
}
