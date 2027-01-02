import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/market_savings.dart';
import '../logic/money.dart';
import '../logic/money_overview.dart';
import '../logic/net_worth.dart';
import '../state/holdings_store.dart';
import '../state/settings_controller.dart';
import 'holdings_screen.dart';
import 'theme.dart';

Color marketLightColor(BuildContext pContext, MoneyLight pLight) => switch (pLight) {
  MoneyLight.good => Colors.green.shade400,
  MoneyLight.watch => Colors.amber.shade600,
  MoneyLight.bad => Theme.of(pContext).colorScheme.error,
};

IconData _placeIcon(HoldingPlace pPlace) =>
    pPlace == HoldingPlace.stocks ? Icons.show_chart : Icons.groups_outlined;

/// L'épargne salariale et la bourse : le total, puis chaque produit avec son feu (âge de la dernière
/// valeur) ; un produit s'ouvre pour mettre sa valeur à jour.
class MarketSavingsScreen extends StatelessWidget {
  const MarketSavingsScreen({super.key, required this.settings, required this.now});

  final SettingsController settings;
  final DateTime now;

  Widget _total(BuildContext pContext, IconData pIcon, String pLabel, String pValue) {
    final vColors = Theme.of(pContext).extension<JalonColors>() ?? JalonColors.night;

    return Expanded(
      child: Column(
        children: [
          Icon(pIcon, color: vColors.upkeep),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              pValue,
              style: Theme.of(
                pContext,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          Text(
            pLabel,
            style: Theme.of(pContext).textTheme.bodySmall?.copyWith(color: vColors.muted),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vColors = Theme.of(pContext).extension<JalonColors>() ?? JalonColors.night;
    String vMoney(int pCents) => formatMoney(pCents, pLanguage: vLanguage);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.marketSavingsTitle)),
      body: ListenableBuilder(
        listenable: settings,
        builder: (pContext, _) {
          final vResult = marketSavings(settings.holdings, now);
          if (vResult.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  vTexts.marketSavingsEmpty,
                  key: const Key('market-empty'),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                key: const Key('market-totals'),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _total(
                        pContext,
                        Icons.groups_outlined,
                        vTexts.marketSavingsEmployee,
                        vMoney(vResult.employeeCents),
                      ),
                      _total(
                        pContext,
                        Icons.show_chart,
                        vTexts.marketSavingsStocks,
                        vMoney(vResult.stocksCents),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              for (final vProduct in vResult.products)
                Card(
                  key: Key('market-product-${vProduct.holding.id}'),
                  child: ListTile(
                    leading: Icon(_placeIcon(vProduct.place), color: vColors.upkeep),
                    title: Text(vProduct.holding.name),
                    subtitle: Text(
                      vProduct.holding.updatedOn == null
                          ? vTexts.marketSavingsNoDate
                          : vTexts.marketSavingsUpdated(
                              MaterialLocalizations.of(
                                pContext,
                              ).formatShortDate(vProduct.holding.updatedOn!),
                            ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          vMoney(vProduct.holding.cents),
                          style: Theme.of(pContext).textTheme.titleMedium,
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.circle,
                          size: 16,
                          key: Key('market-light-${vProduct.holding.id}-${vProduct.light.name}'),
                          color: marketLightColor(pContext, vProduct.light),
                        ),
                      ],
                    ),
                    onTap: () => Navigator.of(pContext).push(
                      MaterialPageRoute<void>(
                        builder: (_) => HoldingsScreen(settings: settings, now: now),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
