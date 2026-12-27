import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/cash_flow.dart';
import '../logic/due.dart';
import '../logic/money.dart';
import '../logic/profiles.dart';
import '../logic/savings.dart';
import '../logic/savings_pace.dart';
import '../logic/statement.dart' show parseSignedCents;
import '../state/cap_reserve_store.dart';
import '../state/settings_controller.dart';
import 'borne_mark.dart';
import 'figure_row.dart';
import 'savings_pace_section.dart';

/// Objectifs d'épargne : combien de côté, combien par mois, et le mois où la somme sera atteinte si
/// le rythme tient. Tout reste sur le téléphone.
class SavingsScreen extends StatelessWidget {
  const SavingsScreen({
    super.key,
    required this.settings,
    required this.now,
    this.suggestedCents = 0,
    this.detectedCents = 0,
    this.flow = const [],
  });

  final SettingsController settings;
  final DateTime now;

  /// Montant mensuel proposé par les relevés, préremplit un nouvel objectif.
  final int suggestedCents;

  /// Épargne nette moyenne par mois lue dans les relevés ; 0 quand rien n'est détecté.
  final int detectedCents;

  /// Flux mois par mois lu dans les relevés ; vide sans relevé.
  final List<CashFlowMonth> flow;

  Future<void> _edit(BuildContext pContext, [SavingsGoal? pGoal]) async {
    final vResult = await showDialog<List<String>>(
      context: pContext,
      builder: (pDialog) => _GoalForm(
        goal: pGoal,
        suggestedCents: suggestedCents,
        euros: _euros,
        autoAvailable: flow.isNotEmpty,
        now: now,
      ),
    );
    if (vResult == null) {
      return;
    }
    final vNameText = vResult[0].trim();
    final vTargetCents = parseSignedCents(vResult[1]);
    final vSavedCents = parseSignedCents(vResult[2]) ?? 0;
    final vMonthlyCents = parseSignedCents(vResult[3]) ?? 0;
    if (vNameText.isNotEmpty && vTargetCents != null && vTargetCents > 0) {
      final vAuto = vResult.length > 4 && vResult[4] == '1';
      if (vAuto) {
        // Un seul objectif se remplit tout seul : les autres reprennent leur somme saisie
        for (final vOther in settings.goals) {
          if (vOther.id != pGoal?.id && vOther.autoFrom != null) {
            await settings.setGoal(vOther.copyWith(clearAuto: true));
          }
        }
      }
      await settings.setGoal(
        SavingsGoal(
          id: pGoal?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
          name: vNameText,
          targetCents: vTargetCents,
          savedCents: vSavedCents < 0 ? 0 : vSavedCents,
          monthlyCents: vMonthlyCents < 0 ? 0 : vMonthlyCents,
          ownerId: pGoal?.ownerId ?? ownerForNew(settings.profileView),
          autoFrom: vAuto ? (pGoal?.autoFrom ?? DateTime(now.year, now.month)) : null,
          dueMonth: vResult.length > 5 && vResult[5].isNotEmpty
              ? DateTime.tryParse('${vResult[5]}-01')
              : null,
        ),
      );
    }
  }

  String _euros(int? pCents) => pCents == null ? '' : (pCents / 100).toStringAsFixed(2);

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vMonthName = DateFormat.yMMMM(vLanguage);
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.savingsTitle)),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('goal-add'),
        onPressed: () => _edit(pContext),
        icon: const Icon(Icons.add),
        label: Text(vTexts.savingsAdd),
      ),
      body: ListenableBuilder(
        listenable: settings,
        builder: (pBuilder, _) {
          final vGoals = inView(settings.goals, settings.profileView, (pGoal) => pGoal.ownerId);

          return ListView(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 88),
            children: [
              if (detectedCents != 0)
                FigureRow(
                  key: const Key('savings-detected'),
                  figures: [
                    Figure(label: vTexts.savingsDetected, value: money(detectedCents)),
                    Figure(
                      label: vTexts.savingsPlanned,
                      value: money(vGoals.fold(0, (pSum, pGoal) => pSum + pGoal.monthlyCents)),
                    ),
                  ],
                ),
              if (vGoals.isNotEmpty)
                SwitchListTile(
                  key: const Key('cap-reserve-switch'),
                  secondary: const Icon(Icons.speed),
                  title: Text(vTexts.capReserveTitle),
                  subtitle: Text(vTexts.capReserveHint),
                  value: settings.capReserveGoals,
                  onChanged: (pOn) => settings.setCapReserveGoals(pOn: pOn),
                ),
              if (vGoals.isEmpty)
                EmptyNote(
                  text: vTexts.savingsEmpty,
                  icon: Icons.savings_outlined,
                  family: DueFamily.subscription,
                ),
              ...savingsPaceSection(pContext, pFlow: flow, pGoals: vGoals, pNow: now),
              for (final vRaw in vGoals)
                if (withDetected(vRaw, flow) case final SavingsGoal vGoal)
                  ListTile(
                    key: Key('goal-${vGoal.id}'),
                    title: Text(vGoal.name),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LinearProgressIndicator(value: vGoal.ratio),
                        const SizedBox(height: 4),
                        Text(
                          vTexts.savingsProgress(money(vGoal.savedCents), money(vGoal.targetCents)),
                        ),
                        if (vGoal.neededMonthlyCents(now) case final int vNeeded
                            when !vGoal.reached)
                          Text(
                            vTexts.savingsNeeded(
                              vMonthName.format(vGoal.dueMonth!),
                              money(vNeeded),
                            ),
                            key: Key('goal-needed-${vGoal.id}'),
                          ),
                        if (vRaw.autoFrom != null)
                          Text(
                            vTexts.savingsAutoNote(money(autoSavedCents(vRaw, flow))),
                            key: Key('goal-auto-${vGoal.id}'),
                          ),
                        Text(
                          vGoal.reached
                              ? vTexts.savingsReached
                              : vGoal.reachMonth(now) == null
                              ? vTexts.savingsNoRhythm
                              : vTexts.savingsReachOn(
                                  vMonthName.format(vGoal.reachMonth(now)!),
                                  money(vGoal.monthlyCents),
                                ),
                          key: Key('goal-date-${vGoal.id}'),
                        ),
                      ],
                    ),
                    onTap: () => _edit(pContext, vRaw),
                    trailing: IconButton(
                      key: Key('goal-delete-${vGoal.id}'),
                      tooltip: vTexts.deleteItem,
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => settings.removeGoal(vGoal.id),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

/// Boîte de saisie d'un objectif : ses champs vivent et se libèrent avec elle.
class _GoalForm extends StatefulWidget {
  const _GoalForm({
    required this.goal,
    required this.suggestedCents,
    required this.euros,
    required this.autoAvailable,
    required this.now,
  });

  final SavingsGoal? goal;
  final int suggestedCents;
  final String Function(int?) euros;
  final bool autoAvailable;
  final DateTime now;

  @override
  State<_GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends State<_GoalForm> {
  late final _name = TextEditingController(text: widget.goal?.name ?? '');
  late final _target = TextEditingController(text: widget.euros(widget.goal?.targetCents));
  late final _saved = TextEditingController(text: widget.euros(widget.goal?.savedCents));
  late final _monthly = TextEditingController(
    text: widget.euros(
      widget.goal?.monthlyCents ?? (widget.suggestedCents > 0 ? widget.suggestedCents : null),
    ),
  );

  late var _auto = widget.goal?.autoFrom != null;
  late DateTime? _due = widget.goal?.dueMonth == null
      ? null
      : DateTime(widget.goal!.dueMonth!.year, widget.goal!.dueMonth!.month);

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    _saved.dispose();
    _monthly.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      title: Text(vTexts.savingsAdd),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('goal-name'),
              controller: _name,
              decoration: InputDecoration(labelText: vTexts.savingsName),
            ),
            TextField(
              key: const Key('goal-target'),
              controller: _target,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: vTexts.savingsTarget),
            ),
            TextField(
              key: const Key('goal-saved'),
              controller: _saved,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: vTexts.savingsSaved),
            ),
            TextField(
              key: const Key('goal-monthly'),
              controller: _monthly,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: vTexts.savingsMonthly),
            ),
            DropdownButtonFormField<DateTime?>(
              key: const Key('goal-due'),
              initialValue: _due,
              decoration: InputDecoration(labelText: vTexts.savingsDue),
              items: [
                DropdownMenuItem<DateTime?>(value: null, child: Text(vTexts.savingsNoDue)),
                for (var vIndex = 1; vIndex <= 24; vIndex++)
                  DropdownMenuItem<DateTime?>(
                    value: DateTime(widget.now.year, widget.now.month + vIndex),
                    child: Text(
                      DateFormat.yMMMM(
                        Localizations.localeOf(pContext).toString(),
                      ).format(DateTime(widget.now.year, widget.now.month + vIndex)),
                    ),
                  ),
              ],
              onChanged: (pValue) => setState(() => _due = pValue),
            ),
            if (widget.autoAvailable)
              SwitchListTile(
                key: const Key('goal-auto'),
                contentPadding: EdgeInsets.zero,
                title: Text(vTexts.savingsAuto),
                value: _auto,
                onChanged: (pValue) => setState(() => _auto = pValue),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(pContext).pop(), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('goal-save'),
          onPressed: () => Navigator.of(pContext).pop([
            _name.text,
            _target.text,
            _saved.text,
            _monthly.text,
            _auto ? '1' : '0',
            _due == null ? '' : '${_due!.year}-${_due!.month.toString().padLeft(2, '0')}',
          ]),
          child: Text(vTexts.save),
        ),
      ],
    );
  }
}
