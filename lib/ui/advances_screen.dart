import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/advances.dart';
import '../logic/due.dart';
import '../logic/money.dart';
import '../logic/profiles.dart';
import '../logic/statement.dart' show parseSignedCents;
import '../state/advances_store.dart';
import '../state/settings_controller.dart';
import 'borne_mark.dart';
import 'figure_row.dart';

/// Avances entre proches : ce qu'on me doit, ce que je dois, qui est en retard, et le partage d'une
/// dépense à deux. Tout reste sur le téléphone.
class AdvancesScreen extends StatelessWidget {
  const AdvancesScreen({super.key, required this.settings, required this.now});

  final SettingsController settings;
  final DateTime now;

  Future<void> _add(BuildContext pContext) async {
    final vResult = await showDialog<_NewAdvance>(
      context: pContext,
      builder: (pDialog) => const _AdvanceForm(),
    );
    if (vResult == null) {
      return;
    }
    await settings.setAdvance(
      Advance(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        who: vResult.who,
        label: vResult.label,
        cents: vResult.cents,
        date: DateTime(now.year, now.month, now.day),
        ownerId: ownerForNew(settings.profileView),
      ),
    );
  }

  Future<void> _repay(BuildContext pContext, Advance pAdvance) async {
    final vCents = await showDialog<int>(
      context: pContext,
      builder: (pDialog) => _RepayForm(remainingCents: pAdvance.remainingCents),
    );
    if (vCents != null && vCents > 0) {
      final vTotal = pAdvance.repaidCents + vCents;
      await settings.setAdvance(
        pAdvance.copyWith(
          repaidCents: vTotal > pAdvance.cents.abs() ? pAdvance.cents.abs() : vTotal,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLocale = Localizations.localeOf(pContext);
    String money(int pCents) => formatMoney(pCents, pLanguage: vLocale.languageCode);
    final vDay = DateFormat.yMMMd(vLocale.toString());

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.advancesTitle)),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('advance-add'),
        onPressed: () => _add(pContext),
        icon: const Icon(Icons.add),
        label: Text(vTexts.advancesAdd),
      ),
      body: ListenableBuilder(
        listenable: settings,
        builder: (pBuilder, _) {
          final vAll = inView(settings.advances, settings.profileView, (pOne) => pOne.ownerId);
          final vOpen = [
            for (final vOne in vAll)
              if (!vOne.settled) vOne,
          ];
          final vBalance = advanceBalance(vAll, now);
          final vError = Theme.of(pContext).colorScheme.error;

          return ListView(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 88),
            children: [
              if (vAll.isEmpty)
                EmptyNote(
                  text: vTexts.advancesEmpty,
                  icon: Icons.swap_horiz,
                  family: DueFamily.subscription,
                )
              else
                FigureRow(
                  key: const Key('advances-balance'),
                  figures: [
                    Figure(label: vTexts.advancesOwedToMe, value: money(vBalance.owedToMeCents)),
                    Figure(label: vTexts.advancesIOwe, value: money(vBalance.iOweCents)),
                    if (vBalance.late > 0)
                      Figure(
                        label: vTexts.advancesLate,
                        value: '${vBalance.late}',
                        color: vError,
                      ),
                  ],
                ),
              for (final (vWho, vNet) in balanceByPerson(vAll))
                ListTile(
                  key: Key('advance-person-$vWho'),
                  dense: true,
                  title: Text(vWho),
                  trailing: Text(
                    vNet > 0
                        ? vTexts.advancesTheyOwe(money(vNet))
                        : vTexts.advancesYouOwe(money(-vNet)),
                  ),
                ),
              for (final vOne in vOpen)
                ListTile(
                  key: Key('advance-${vOne.id}'),
                  title: Text(
                    vOne.label.isEmpty ? vOne.who : '${vOne.who} · ${vOne.label}',
                  ),
                  subtitle: Text(
                    '${vDay.format(vOne.date)} · ${vTexts.advancesLeft(money(vOne.remainingCents))}',
                    style: isLate(vOne, now) ? TextStyle(color: vError) : null,
                    key: Key('advance-left-${vOne.id}'),
                  ),
                  leading: Icon(vOne.owedToMe ? Icons.call_made : Icons.call_received),
                  onTap: () => _repay(pContext, vOne),
                  trailing: IconButton(
                    key: Key('advance-delete-${vOne.id}'),
                    tooltip: vTexts.deleteItem,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => settings.removeAdvance(vOne.id),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _NewAdvance {
  const _NewAdvance(this.who, this.label, this.cents);

  final String who;
  final String label;
  final int cents;
}

/// Saisie d'une avance : ses champs vivent et se libèrent avec la boîte.
class _AdvanceForm extends StatefulWidget {
  const _AdvanceForm();

  @override
  State<_AdvanceForm> createState() => _AdvanceFormState();
}

class _AdvanceFormState extends State<_AdvanceForm> {
  final _who = TextEditingController();
  final _label = TextEditingController();
  final _amount = TextEditingController();
  var _theyOwe = true;
  var _split = false;

  @override
  void dispose() {
    _who.dispose();
    _label.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _submit() {
    final vCents = parseSignedCents(_amount.text);
    final vWho = _who.text.trim();
    if (vCents == null || vCents == 0 || vWho.isEmpty) {
      return;
    }
    final vBase = _split ? halfShareCents(vCents) : vCents.abs();
    Navigator.of(context).pop(_NewAdvance(vWho, _label.text.trim(), _theyOwe ? vBase : -vBase));
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      title: Text(vTexts.advancesAdd),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SegmentedButton<bool>(
              key: const Key('advance-direction'),
              segments: [
                ButtonSegment(value: true, label: Text(vTexts.advancesTheyOweShort)),
                ButtonSegment(value: false, label: Text(vTexts.advancesIOweShort)),
              ],
              selected: {_theyOwe},
              onSelectionChanged: (pValue) => setState(() => _theyOwe = pValue.first),
            ),
            TextField(
              key: const Key('advance-who'),
              controller: _who,
              decoration: InputDecoration(labelText: vTexts.advancesWho),
            ),
            TextField(
              key: const Key('advance-label'),
              controller: _label,
              decoration: InputDecoration(labelText: vTexts.advancesLabel),
            ),
            TextField(
              key: const Key('advance-amount'),
              controller: _amount,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: vTexts.advancesAmount),
            ),
            CheckboxListTile(
              key: const Key('advance-split'),
              contentPadding: EdgeInsets.zero,
              title: Text(vTexts.advancesSplit),
              value: _split,
              onChanged: (pValue) => setState(() => _split = pValue ?? false),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(pContext).pop(), child: Text(vTexts.cancel)),
        FilledButton(key: const Key('advance-save'), onPressed: _submit, child: Text(vTexts.save)),
      ],
    );
  }
}

/// Saisie d'un remboursement, prérempli du reste à rendre.
class _RepayForm extends StatefulWidget {
  const _RepayForm({required this.remainingCents});

  final int remainingCents;

  @override
  State<_RepayForm> createState() => _RepayFormState();
}

class _RepayFormState extends State<_RepayForm> {
  late final _amount = TextEditingController(
    text: (widget.remainingCents / 100).toStringAsFixed(2),
  );

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      title: Text(vTexts.advancesRepay),
      content: TextField(
        key: const Key('advance-repay-amount'),
        controller: _amount,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(labelText: vTexts.advancesAmount),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(pContext).pop(), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('advance-repay-save'),
          onPressed: () => Navigator.of(pContext).pop(parseSignedCents(_amount.text)),
          child: Text(vTexts.save),
        ),
      ],
    );
  }
}
