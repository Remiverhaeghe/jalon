import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/due.dart';
import '../logic/loans.dart';
import '../logic/money.dart';
import '../logic/net_worth.dart';
import '../logic/profiles.dart';
import '../state/holdings_store.dart';
import '../state/loans_store.dart';
import '../state/settings_controller.dart';
import 'borne_mark.dart';
import 'figure_row.dart';

/// Patrimoine saisi à la main : comptes et placements, disponible ou bloqué, et le net après les
/// crédits suivis. Tout reste sur le téléphone.
class HoldingsScreen extends StatelessWidget {
  const HoldingsScreen({super.key, required this.settings, required this.now});

  final SettingsController settings;
  final DateTime now;

  Future<void> _add(BuildContext pContext) async {
    final vHolding = await showDialog<Holding>(
      context: pContext,
      builder: (pDialog) => const _HoldingForm(),
    );
    if (vHolding != null) {
      await settings.setHolding(
        Holding(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          name: vHolding.name,
          kind: vHolding.kind,
          cents: vHolding.cents,
          ownerId: ownerForNew(settings.profileView),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.holdingsTitle)),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('holding-add'),
        onPressed: () => _add(pContext),
        icon: const Icon(Icons.add),
        label: Text(vTexts.holdingsAdd),
      ),
      body: ListenableBuilder(
        listenable: settings,
        builder: (pBuilder, _) {
          final vAll = inView(settings.holdings, settings.profileView, (pOne) => pOne.ownerId);
          final vDebt = inView(
            settings.loans,
            settings.profileView,
            (pOne) => pOne.ownerId,
          ).fold(0, (pSum, pOne) => pSum + loanState(pOne, now).remainingCents);
          final vWorth = netWorthOf(vAll, pDebtCents: vDebt);

          return ListView(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 88),
            children: [
              if (vAll.isEmpty)
                EmptyNote(
                  text: vTexts.holdingsEmpty,
                  icon: Icons.savings_outlined,
                  family: DueFamily.subscription,
                )
              else ...[
                FigureRow(
                  key: const Key('holdings-summary'),
                  figures: [
                    Figure(label: vTexts.holdingsTotal, value: money(vWorth.totalCents)),
                    Figure(label: vTexts.holdingsNet, value: money(vWorth.netCents)),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: LinearProgressIndicator(
                    key: const Key('holdings-share'),
                    value: vWorth.availableShare.clamp(0, 1).toDouble(),
                    minHeight: 10,
                  ),
                ),
                FigureRow(
                  key: const Key('holdings-split'),
                  figures: [
                    Figure(label: vTexts.holdingsAvailable, value: money(vWorth.availableCents)),
                    Figure(label: vTexts.holdingsBlocked, value: money(vWorth.blockedCents)),
                  ],
                ),
              ],
              for (final vOne in vAll)
                ListTile(
                  key: Key('holding-${vOne.id}'),
                  leading: Icon(
                    vOne.kind == HoldingKind.blocked ? Icons.lock_outline : Icons.lock_open,
                  ),
                  title: Text(vOne.name),
                  subtitle: Text(money(vOne.cents)),
                  trailing: IconButton(
                    key: Key('holding-delete-${vOne.id}'),
                    tooltip: vTexts.deleteItem,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => settings.removeHolding(vOne.id),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Saisie d'un compte : ses champs vivent et se libèrent avec la boîte.
class _HoldingForm extends StatefulWidget {
  const _HoldingForm();

  @override
  State<_HoldingForm> createState() => _HoldingFormState();
}

class _HoldingFormState extends State<_HoldingForm> {
  final _name = TextEditingController();
  final _amount = TextEditingController();
  var _kind = HoldingKind.available;

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _submit() {
    final vCents = parseCents(_amount.text);
    final vName = _name.text.trim();
    if (vName.isEmpty || vCents == null) {
      return;
    }
    Navigator.of(context).pop(Holding(id: '', name: vName, kind: _kind, cents: vCents));
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      title: Text(vTexts.holdingsAdd),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('holding-name'),
              controller: _name,
              decoration: InputDecoration(labelText: vTexts.holdingsName),
            ),
            TextField(
              key: const Key('holding-amount'),
              controller: _amount,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: vTexts.holdingsAmount),
            ),
            const SizedBox(height: 8),
            SegmentedButton<HoldingKind>(
              key: const Key('holding-kind'),
              segments: [
                ButtonSegment(value: HoldingKind.available, label: Text(vTexts.holdingsAvailable)),
                ButtonSegment(value: HoldingKind.blocked, label: Text(vTexts.holdingsBlocked)),
              ],
              selected: {_kind},
              onSelectionChanged: (pSet) => setState(() => _kind = pSet.first),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(pContext).pop(), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('holding-save'),
          onPressed: _submit,
          child: Text(vTexts.save),
        ),
      ],
    );
  }
}
