import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/net_worth.dart';
import '../logic/real_worth.dart';
import '../logic/profiles.dart';
import '../logic/quotes.dart';
import '../state/holding_costs_store.dart';
import '../net/quote_link.dart';
import '../state/holdings_store.dart';
import '../state/quotes_runner.dart';
import '../state/settings_controller.dart';
import 'holding_costs_dialog.dart';
import 'theme.dart';

/// « Ce que j'ai vraiment » : la valeur de chaque placement après l'impôt d'un retrait, ce que coûtent
/// les frais et si le placement rapporte plus qu'il ne coûte, par banque et organisme.
class RealWorthScreen extends StatelessWidget {
  const RealWorthScreen({super.key, required this.settings, required this.now, this.quotes});

  final SettingsController settings;
  final DateTime now;

  Future<void> _askWithdrawal(
    BuildContext pContext,
    Holding pHolding,
    HoldingCosts? pCosts,
    String Function(int) pMoney,
  ) => showDialog<void>(
    context: pContext,
    builder: (pDialog) =>
        _WithdrawalDialog(holding: pHolding, costs: pCosts, now: now, money: pMoney),
  );

  /// Lien de cours ; null quand la plate-forme n'en a pas.
  final QuoteLink? quotes;

  Future<void> _askKey(BuildContext pContext) async {
    final vTexts = AppLocalizations.of(pContext);
    final vController = TextEditingController();
    final vKey = await showDialog<String>(
      context: pContext,
      builder: (pDialog) => AlertDialog(
        title: Text(vTexts.quotesKey),
        content: TextField(
          key: const Key('quotes-key-field'),
          controller: vController,
          decoration: InputDecoration(helperText: vTexts.quotesKeyHint),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(pDialog), child: Text(vTexts.cancel)),
          FilledButton(
            key: const Key('quotes-key-save'),
            onPressed: () => Navigator.pop(pDialog, vController.text.trim()),
            child: Text(vTexts.save),
          ),
        ],
      ),
    );
    if (vKey != null && isQuoteKey(vKey)) {
      await quotes!.saveKey(vKey);
    }
  }

  Future<void> _refresh(BuildContext pContext) async {
    final vTexts = AppLocalizations.of(pContext);
    final vMessenger = ScaffoldMessenger.of(pContext);
    final vRun = await refreshQuotes(settings, quotes!, now);
    vMessenger.showSnackBar(
      SnackBar(
        content: Text(
          [
            vTexts.quotesDone(vRun.updated),
            if (vRun.skipped + vRun.failed > 0) vTexts.quotesLeft(vRun.skipped + vRun.failed),
          ].join(' · '),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.realWorthTitle)),
      body: ListenableBuilder(
        listenable: settings,
        builder: (pBuilderContext, _) {
          final vColors = JalonColors.of(pBuilderContext);
          final vAll = inView(settings.holdings, settings.profileView, (pOne) => pOne.ownerId);
          final vCosts = settings.holdingCosts;
          DateTime? opened(Holding pOne) => pOne.openedOn;
          final vGroups = byOrganization(vAll, vCosts, opened, now);
          final vValue = vGroups.fold(0, (pSum, pOne) => pSum + pOne.valueCents);
          final vTax = vGroups.fold(0, (pSum, pOne) => pSum + pOne.taxCents);

          Color colorOf(Profitability pLevel) => switch (pLevel) {
            Profitability.good => vColors.subscription,
            Profitability.watch => vColors.warranty,
            Profitability.bad => Theme.of(pBuilderContext).colorScheme.error,
            Profitability.unknown => vColors.muted,
          };

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                key: const Key('real-total'),
                child: ListTile(
                  title: Text(
                    money(vValue - vTax),
                    style: Theme.of(pBuilderContext).textTheme.headlineSmall,
                  ),
                  subtitle: Text(vTexts.realWorthSummary(money(vValue), money(vTax))),
                ),
              ),
              SwitchListTile(
                key: const Key('quotes-enabled'),
                title: Text(vTexts.quotesOnline),
                subtitle: Text(vTexts.quotesOnlineHint),
                value: settings.quotesEnabled,
                onChanged: quotes == null ? null : settings.setQuotesEnabled,
              ),
              if (settings.quotesEnabled && quotes != null)
                ListTile(
                  key: const Key('quotes-key'),
                  leading: const Icon(Icons.vpn_key_outlined),
                  title: Text(vTexts.quotesKey),
                  onTap: () => _askKey(pBuilderContext),
                ),
              if (settings.quotesEnabled && quotes != null)
                TextButton.icon(
                  key: const Key('quotes-refresh'),
                  onPressed: () => _refresh(pBuilderContext),
                  icon: const Icon(Icons.sync),
                  label: Text(vTexts.quotesRefresh),
                ),
              for (final vGroup in vGroups)
                Card(
                  key: Key('real-org-${vGroup.name}'),
                  margin: const EdgeInsets.only(top: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          vGroup.name.isEmpty ? vTexts.realWorthNoOrganization : vGroup.name,
                          style: Theme.of(pBuilderContext).textTheme.titleMedium,
                        ),
                        Text(
                          vTexts.realWorthOrganization(
                            money(vGroup.netCents),
                            money(vGroup.taxCents),
                            money(vGroup.costsCents),
                          ),
                        ),
                        for (final vId in vGroup.holdingIds)
                          Builder(
                            builder: (_) {
                              final vHolding = vAll.firstWhere((pOne) => pOne.id == vId);
                              final vOwn = vCosts
                                  .where((pOne) => pOne.holdingId == vId)
                                  .firstOrNull;
                              final vWorth = realWorth(vHolding, vOwn, vHolding.openedOn, now);

                              return ListTile(
                                key: Key('real-holding-$vId'),
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(
                                  (vOwn?.annualFeeBp ?? 0) >= highFeeBp
                                      ? Icons.warning_amber_rounded
                                      : Icons.circle,
                                  size: 14,
                                  color: (vOwn?.annualFeeBp ?? 0) >= highFeeBp
                                      ? Theme.of(pBuilderContext).colorScheme.error
                                      : colorOf(vWorth.profitability),
                                ),
                                title: Text(vHolding.name),
                                subtitle: Text(
                                  [
                                    vWorth.known
                                        ? vTexts.realWorthLine(
                                            money(vWorth.netCents),
                                            money(vWorth.gainCents),
                                          )
                                        : vTexts.realWorthUnknown,
                                    if (vOwn?.euroPercent case final int vEuro)
                                      vTexts.realWorthSplit(vEuro, 100 - vEuro),
                                    if (yearlyFeeCents(vHolding, vOwn) > 0)
                                      vTexts.realWorthFees(money(yearlyFeeCents(vHolding, vOwn))),
                                    if (annualReturnBp(vHolding, vOwn, vHolding.openedOn, now)
                                        case final int vReturn)
                                      vTexts.realWorthReturn((vReturn / 100).toStringAsFixed(1)),

                                    if (etfSavingCents(vHolding, vOwn) > 0)
                                      vTexts.realWorthEtf(money(etfSavingCents(vHolding, vOwn))),
                                  ].join('\n'),
                                ),
                                trailing: vWorth.known
                                    ? IconButton(
                                        key: Key('real-withdraw-$vId'),
                                        tooltip: vTexts.withdrawTitle,
                                        icon: const Icon(Icons.output_outlined),
                                        onPressed: () =>
                                            _askWithdrawal(pBuilderContext, vHolding, vOwn, money),
                                      )
                                    : const Icon(Icons.edit_outlined),
                                onTap: () async {
                                  final vNew = await askHoldingCosts(
                                    pBuilderContext,
                                    vOwn ?? HoldingCosts(holdingId: vId),
                                  );
                                  if (vNew != null) {
                                    await settings.setHoldingCosts(vNew);
                                  }
                                },
                              );
                            },
                          ),
                      ],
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

/// Simulation d'un retrait partiel : on tape un montant, on voit ce qu'on touche après impôt.
class _WithdrawalDialog extends StatefulWidget {
  const _WithdrawalDialog({
    required this.holding,
    required this.costs,
    required this.now,
    required this.money,
  });

  final Holding holding;
  final HoldingCosts? costs;
  final DateTime now;
  final String Function(int) money;

  @override
  State<_WithdrawalDialog> createState() => _WithdrawalDialogState();
}

class _WithdrawalDialogState extends State<_WithdrawalDialog> {
  final _amount = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vResult = partialWithdrawal(
      widget.holding,
      widget.costs,
      widget.holding.openedOn,
      widget.now,
      parseCents(_amount.text) ?? 0,
    );

    return AlertDialog(
      title: Text(vTexts.withdrawTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('withdraw-amount'),
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: vTexts.withdrawAmount),
            onChanged: (_) => setState(() {}),
          ),
          if (vResult != null)
            Text(
              vTexts.withdrawResult(widget.money(vResult.netCents), widget.money(vResult.taxCents)),
              key: const Key('withdraw-result'),
            ),
        ],
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(pContext), child: Text(vTexts.cancel))],
    );
  }
}
