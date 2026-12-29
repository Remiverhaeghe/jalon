import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/euro_amount.dart';
import '../logic/money.dart';
import '../logic/placement.dart';
import '../logic/wealth_outlook.dart';
import '../logic/net_worth.dart';
import '../state/holdings_store.dart';
import '../state/placement_store.dart';
import '../state/settings_controller.dart';

String _productLabel(AppLocalizations pTexts, SavingsProduct pProduct) => switch (pProduct) {
  SavingsProduct.livretA => pTexts.placementLivretA,
  SavingsProduct.ldds => pTexts.placementLdds,
  SavingsProduct.lep => pTexts.placementLep,
  SavingsProduct.pel => pTexts.placementPel,
  SavingsProduct.lifeInsurance => pTexts.placementLife,
};

/// « Où placer mon argent » : ce qu'il faut garder sur le compte courant, ce qui peut être placé,
/// dans quel placement et ce que cela rapporte. Une simulation sur des taux réglés à la main, pas
/// un conseil en investissement. Tout reste sur le téléphone.
class PlacementScreen extends StatelessWidget {
  const PlacementScreen({super.key, required this.settings});

  final SettingsController settings;

  Future<void> _editRate(BuildContext pContext, RateOption pRate) async {
    final vTexts = AppLocalizations.of(pContext);
    final vController = TextEditingController(text: (pRate.rateBp / 100).toStringAsFixed(2));
    final vOk = await showDialog<bool>(
      context: pContext,
      builder: (pDialog) => AlertDialog(
        title: Text(_productLabel(vTexts, pRate.product)),
        content: TextField(
          key: const Key('placement-rate-field'),
          controller: vController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: vTexts.placementRateField),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(pDialog).pop(false), child: Text(vTexts.cancel)),
          FilledButton(
            key: const Key('placement-rate-save'),
            onPressed: () => Navigator.of(pDialog).pop(true),
            child: Text(vTexts.save),
          ),
        ],
      ),
    );
    final vCents = parseEuroCents(vController.text);
    if (vOk == true && vCents != null) {
      await settings.setPlacementRate(pRate.product, vCents);
    }
  }

  Map<SavingsProduct, int> _held() => settings.placementHeld([
    for (final vOne in settings.holdings) (name: vOne.name, cents: vOne.cents),
  ]);

  /// L'argent disponible : les comptes et placements disponibles suivis, sinon le solde saisi.
  ({int months, PrecautionLevel level})? _precautionOf(int? pBalance) {
    final vTracked = settings.holdings.where((pOne) => pOne.kind == HoldingKind.available);
    final vAvailable = vTracked.isEmpty
        ? (pBalance ?? 0)
        : vTracked.fold(0, (pSum, pOne) => pSum + pOne.cents);

    return precaution(vAvailable, settings.placementSpentCents);
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    String vMoney(int pCents) => formatMoney(pCents, pLanguage: vLanguage);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.placementTitle)),
      body: ListenableBuilder(
        listenable: settings,
        builder: (pContext, _) {
          final vBalance = settings.accountBalanceCents;
          final vRates = settings.placementRates;
          final vPlan = vBalance == null
              ? null
              : placementPlan(
                  pBalanceCents: vBalance,
                  pMonthlySpentCents: settings.placementSpentCents,
                  pHeld: _held(),
                  pRates: vRates,
                  pLepEligible: settings.placementLep,
                  pLongTerm: settings.placementLongTerm,
                );

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                key: const Key('placement-balance'),
                initialValue: vBalance == null ? '' : (vBalance / 100).toStringAsFixed(2),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: vTexts.placementBalance),
                onFieldSubmitted: (pText) {
                  final vCents = parseEuroCents(pText);
                  if (vCents != null) {
                    settings.setAccountBalance(vCents);
                  }
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('placement-spent'),
                initialValue: settings.placementSpentCents == 0
                    ? ''
                    : (settings.placementSpentCents / 100).toStringAsFixed(2),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: vTexts.placementSpent),
                onFieldSubmitted: (pText) {
                  final vCents = parseEuroCents(pText);
                  if (vCents != null) {
                    settings.setPlacementSpent(vCents);
                  }
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('placement-monthly'),
                initialValue: settings.placementMonthlyCents == 0
                    ? ''
                    : (settings.placementMonthlyCents / 100).toStringAsFixed(2),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: vTexts.placementMonthly),
                onFieldSubmitted: (pText) {
                  final vCents = parseEuroCents(pText);
                  if (vCents != null) {
                    settings.setPlacementMonthly(vCents);
                  }
                },
              ),
              SwitchListTile(
                key: const Key('placement-lep'),
                value: settings.placementLep,
                title: Text(vTexts.placementLepRight),
                onChanged: settings.setPlacementLep,
              ),
              SwitchListTile(
                key: const Key('placement-long'),
                value: settings.placementLongTerm,
                title: Text(vTexts.placementLong),
                onChanged: settings.setPlacementLongTerm,
              ),
              const SizedBox(height: 8),
              if (vPlan == null)
                Text(vTexts.placementNoBalance, key: const Key('placement-empty'))
              else ...[
                Card(
                  key: const Key('placement-summary'),
                  child: ListTile(
                    title: Text(vTexts.placementKeep(vMoney(vPlan.keepCents))),
                    subtitle: Text(vTexts.placementIdle(vMoney(vPlan.idleCents))),
                  ),
                ),
                if (vPlan.lines.isEmpty)
                  Text(vTexts.placementNothing, key: const Key('placement-nothing'))
                else ...[
                  for (final vLine in vPlan.lines)
                    Card(
                      child: ListTile(
                        key: Key('placement-line-${vLine.product.name}'),
                        title: Text(_productLabel(vTexts, vLine.product)),
                        subtitle: Text(vTexts.placementLinePerYear(vMoney(vLine.yearlyGainCents))),
                        trailing: Text(
                          vMoney(vLine.putCents),
                          style: Theme.of(pContext).textTheme.titleMedium,
                        ),
                      ),
                    ),
                  Text(
                    vTexts.placementGain(vMoney(vPlan.yearlyGainCents)),
                    key: const Key('placement-gain'),
                    style: Theme.of(pContext).textTheme.titleMedium,
                  ),
                  if (vPlan.leftCents > 0)
                    Text(
                      vTexts.placementLeft(vMoney(vPlan.leftCents)),
                      key: const Key('placement-left'),
                    ),
                ],
              ],
              if (vPlan != null && vPlan.lines.isNotEmpty) ...[
                const SizedBox(height: 8),
                Builder(
                  builder: (pContext) {
                    final vOutlook = projection(
                      pPlan: vPlan,
                      pMonthlyCents: settings.placementMonthlyCents,
                      pRates: vRates,
                    );

                    return Card(
                      key: const Key('placement-projection'),
                      child: ListTile(
                        title: Text(
                          vTexts.placementProjection(
                            vOutlook.years,
                            vMoney(vOutlook.withPlanCents),
                          ),
                        ),
                        subtitle: Text(
                          vTexts.placementProjectionAccount(vMoney(vOutlook.onAccountCents)),
                        ),
                      ),
                    );
                  },
                ),
              ],
              if (_precautionOf(vBalance) case final vSafe?)
                ListTile(
                  key: Key('placement-precaution-${vSafe.level.name}'),
                  leading: Icon(
                    Icons.circle,
                    color: switch (vSafe.level) {
                      PrecautionLevel.good => Colors.green.shade400,
                      PrecautionLevel.watch => Colors.amber.shade600,
                      PrecautionLevel.bad => Theme.of(pContext).colorScheme.error,
                    },
                  ),
                  title: Text(vTexts.placementPrecaution(vSafe.months)),
                ),
              for (final vAlert in ceilingAlerts(_held(), vRates))
                ListTile(
                  key: Key('placement-ceiling-${vAlert.product.name}'),
                  leading: Icon(Icons.warning_amber, color: Colors.amber.shade600),
                  title: Text(
                    vAlert.state == CeilingState.full
                        ? vTexts.placementCeilingFull(_productLabel(vTexts, vAlert.product))
                        : vTexts.placementCeilingAlmost(_productLabel(vTexts, vAlert.product)),
                  ),
                ),
              const SizedBox(height: 16),
              Text(vTexts.placementRates, style: Theme.of(pContext).textTheme.labelLarge),
              for (final vRate in vRates)
                ListTile(
                  key: Key('placement-rate-${vRate.product.name}'),
                  title: Text(_productLabel(vTexts, vRate.product)),
                  trailing: Text('${(vRate.rateBp / 100).toStringAsFixed(2)} %'),
                  onTap: () => _editRate(pContext, vRate),
                ),
              const SizedBox(height: 8),
              Text(vTexts.placementNote, style: Theme.of(pContext).textTheme.bodySmall),
            ],
          );
        },
      ),
    );
  }
}
