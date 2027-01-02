import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/profiles.dart';
import '../logic/trip_plan.dart';
import '../logic/trips.dart';
import '../state/settings_controller.dart';
import '../storage/proof_store.dart';
import 'trip_ticket.dart';

/// Les factures d'un voyage : ce qui est dépensé, ce qui reste à payer, et qui doit combien à qui
/// entre les voyageurs (comme Tricount, sur le téléphone seulement).
class TripBillsScreen extends StatelessWidget {
  const TripBillsScreen({
    super.key,
    required this.settings,
    required this.tripId,
    required this.now,
    this.proofs,
  });

  final SettingsController settings;
  final String tripId;
  final DateTime Function() now;

  /// Pièces jointes chiffrées, pour garder le ticket d'une dépense ; sans elles, pas de bouton.
  final ProofStore? proofs;

  String _nameOf(AppLocalizations pTexts, String pId) {
    if (pId == Profile.meId) {
      return pTexts.profileMe;
    }

    return settings.profiles.where((pOne) => pOne.id == pId).firstOrNull?.name ?? pTexts.profileMe;
  }

  Future<void> _add(BuildContext pContext, Trip pTrip) async {
    final vExpense = await showDialog<TripExpense>(
      context: pContext,
      builder: (pDialog) => _ExpenseDialog(
        trip: pTrip,
        newId: '${now().microsecondsSinceEpoch}-${pTrip.expenses.length}',
        nameOf: (pId) => _nameOf(AppLocalizations.of(pDialog), pId),
      ),
    );
    if (vExpense != null) {
      await settings.setTrip(pTrip.copyWith(expenses: [...pTrip.expenses, vExpense]));
    }
  }

  Future<void> _ticket(BuildContext pContext, Trip pTrip, TripExpense pOne) async {
    final vStore = proofs;
    if (vStore == null) {
      return;
    }
    if (pOne.proof == null) {
      final vWith = await attachTripTicket(pContext, vStore, pOne);
      if (vWith != null) {
        await _change(pTrip, pOne.id, vWith);
      }
    } else if (await showTripTicket(pContext, vStore, pOne)) {
      await _change(pTrip, pOne.id, pOne.withProof(null));
    }
  }

  Future<void> _delete(Trip pTrip, TripExpense pOne) async {
    final vProof = pOne.proof;
    if (vProof != null) {
      await proofs?.remove(vProof);
    }
    await _change(pTrip, pOne.id, null);
  }

  Future<void> _change(Trip pTrip, String pId, TripExpense? pNew) => settings.setTrip(
    pTrip.copyWith(
      expenses: [
        for (final vOne in pTrip.expenses)
          if (vOne.id != pId) vOne else ?pNew,
      ],
    ),
  );

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);

    return ListenableBuilder(
      listenable: settings,
      builder: (pBuilder, _) {
        final vTrip = settings.trips.where((pOne) => pOne.id == tripId).firstOrNull;
        if (vTrip == null) {
          return const Scaffold();
        }
        final vTransfers = vTrip.travellers.length > 1
            ? tripSettlements(vTrip)
            : const <TripTransfer>[];

        return Scaffold(
          appBar: AppBar(title: Text(vTexts.tripBillsTitle(vTrip.destination))),
          floatingActionButton: FloatingActionButton.extended(
            key: const Key('trip-expense-add'),
            onPressed: () => _add(pContext, vTrip),
            icon: const Icon(Icons.add),
            label: Text(vTexts.tripExpenseAdd),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              Row(
                children: [
                  Expanded(
                    child: _Total(
                      key: const Key('trip-spent'),
                      icon: Icons.receipt_long_outlined,
                      label: vTexts.tripSpent,
                      value: money(tripSpentCents(vTrip)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _Total(
                      key: const Key('trip-to-pay'),
                      icon: Icons.schedule,
                      label: vTexts.tripToPay,
                      value: money(tripToPayCents(vTrip)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (vTrip.expenses.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(vTexts.tripExpensesEmpty, textAlign: TextAlign.center),
                ),
              for (final vOne in vTrip.expenses)
                ListTile(
                  key: Key('trip-expense-${vOne.id}'),
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(vOne.planned ? Icons.schedule : Icons.check_circle_outline),
                  title: Text(vOne.label),
                  subtitle: Text(
                    [
                      money(vOne.cents),
                      if (vOne.currency.isNotEmpty)
                        '${(vOne.foreignCents / 100).toStringAsFixed(2)} ${vOne.currency}',
                      _nameOf(vTexts, vOne.paidBy),
                    ].join(' · '),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (proofs != null)
                        IconButton(
                          key: Key('trip-expense-ticket-${vOne.id}'),
                          tooltip: vOne.proof == null
                              ? vTexts.tripTicketAttach
                              : vTexts.tripTicketView,
                          icon: Icon(
                            vOne.proof == null
                                ? Icons.add_a_photo_outlined
                                : Icons.receipt_long_outlined,
                          ),
                          onPressed: () => _ticket(pContext, vTrip, vOne),
                        ),
                      if (vOne.planned)
                        IconButton(
                          key: Key('trip-expense-pay-${vOne.id}'),
                          tooltip: vTexts.tripExpenseMarkPaid,
                          icon: const Icon(Icons.task_alt),
                          onPressed: () => _change(vTrip, vOne.id, vOne.copyWith(planned: false)),
                        ),
                      IconButton(
                        key: Key('trip-expense-delete-${vOne.id}'),
                        tooltip: vTexts.tripExpenseDelete,
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _delete(vTrip, vOne),
                      ),
                    ],
                  ),
                ),
              if (vTrip.travellers.length > 1 && vTrip.expenses.any((pOne) => !pOne.planned)) ...[
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.groups_outlined),
                  title: Text(vTexts.tripShareTitle),
                ),
                if (vTransfers.isEmpty)
                  Text(vTexts.tripShareEven, key: const Key('trip-share-even')),
                for (final vMove in vTransfers)
                  ListTile(
                    key: Key('trip-share-${vMove.from}-${vMove.to}'),
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.swap_horiz),
                    title: Text(
                      vTexts.tripShareLine(
                        _nameOf(vTexts, vMove.from),
                        _nameOf(vTexts, vMove.to),
                        money(vMove.cents),
                      ),
                    ),
                    trailing: IconButton(
                      key: Key('trip-repaid-${vMove.from}-${vMove.to}'),
                      tooltip: vTexts.tripRepaid,
                      icon: const Icon(Icons.task_alt),
                      onPressed: () => settings.setTrip(
                        vTrip.copyWith(
                          repayments: [
                            ...vTrip.repayments,
                            TripRepayment(from: vMove.from, to: vMove.to, cents: vMove.cents),
                          ],
                        ),
                      ),
                    ),
                  ),
                for (final (vAt, vPaid) in vTrip.repayments.indexed)
                  ListTile(
                    key: Key('trip-repayment-$vAt'),
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.check_circle_outline),
                    title: Text(
                      vTexts.tripRepaidLine(
                        _nameOf(vTexts, vPaid.from),
                        _nameOf(vTexts, vPaid.to),
                        money(vPaid.cents),
                      ),
                    ),
                    trailing: IconButton(
                      key: Key('trip-repayment-delete-$vAt'),
                      tooltip: vTexts.tripRepaidUndo,
                      icon: const Icon(Icons.undo),
                      onPressed: () => settings.setTrip(
                        vTrip.copyWith(
                          repayments: [
                            for (final (vIndex, vOther) in vTrip.repayments.indexed)
                              if (vIndex != vAt) vOther,
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({super.key, required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext pContext) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [Icon(icon, size: 18), const SizedBox(width: 6), Text(label)]),
          const SizedBox(height: 4),
          Text(value, style: Theme.of(pContext).textTheme.titleLarge),
        ],
      ),
    ),
  );
}

class _ExpenseDialog extends StatefulWidget {
  const _ExpenseDialog({required this.trip, required this.newId, required this.nameOf});

  final Trip trip;
  final String newId;
  final String Function(String pId) nameOf;

  @override
  State<_ExpenseDialog> createState() => _ExpenseDialogState();
}

class _ExpenseDialogState extends State<_ExpenseDialog> {
  final _label = TextEditingController();
  final _amount = TextEditingController();
  final _currency = TextEditingController();
  final _rate = TextEditingController();
  late String _paidBy = widget.trip.travellers.first;
  var _planned = false;
  var _invalid = false;

  @override
  void dispose() {
    _label.dispose();
    _amount.dispose();
    _currency.dispose();
    _rate.dispose();
    super.dispose();
  }

  void _save() {
    final vTyped = parseCents(_amount.text);
    final vLabel = _label.text.trim();
    final vCurrency = _currency.text.trim().toUpperCase();
    final vRate = vCurrency.isEmpty ? 1.0 : parseRate(_rate.text);
    final vCents = vTyped == null || vRate == null ? null : convertToCents(vTyped, vRate);
    if (vLabel.isEmpty || vCents == null || vCents <= 0) {
      setState(() => _invalid = true);

      return;
    }
    Navigator.of(context).pop(
      TripExpense(
        id: widget.newId,
        label: vLabel,
        cents: vCents,
        paidBy: _paidBy,
        planned: _planned,
        currency: vCurrency,
        foreignCents: vCurrency.isEmpty ? 0 : vTyped!,
      ),
    );
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      title: Text(vTexts.tripExpenseAdd),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const Key('trip-expense-label'),
              controller: _label,
              decoration: InputDecoration(labelText: vTexts.tripExpenseLabel),
            ),
            TextField(
              key: const Key('trip-expense-amount'),
              controller: _amount,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: vTexts.tripExpenseAmount),
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('trip-expense-currency'),
                    controller: _currency,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(labelText: vTexts.tripExpenseCurrency),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    key: const Key('trip-expense-rate'),
                    controller: _rate,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: vTexts.tripExpenseRate),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(vTexts.tripExpensePaidBy),
            Wrap(
              spacing: 8,
              children: [
                for (final vId in widget.trip.travellers)
                  ChoiceChip(
                    key: Key('trip-paid-${vId.isEmpty ? 'me' : vId}'),
                    label: Text(widget.nameOf(vId)),
                    selected: _paidBy == vId,
                    onSelected: (_) => setState(() => _paidBy = vId),
                  ),
              ],
            ),
            SwitchListTile(
              key: const Key('trip-expense-planned'),
              contentPadding: EdgeInsets.zero,
              title: Text(vTexts.tripExpensePlanned),
              value: _planned,
              onChanged: (pOn) => setState(() => _planned = pOn),
            ),
            if (_invalid)
              Text(
                vTexts.tripExpenseInvalid,
                key: const Key('trip-expense-invalid'),
                style: TextStyle(color: Theme.of(pContext).colorScheme.error),
              ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          key: const Key('trip-expense-save'),
          onPressed: _save,
          child: Text(vTexts.save),
        ),
      ],
    );
  }
}
