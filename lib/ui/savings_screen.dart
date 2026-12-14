import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/savings.dart';
import '../logic/statement.dart' show parseSignedCents;
import '../state/settings_controller.dart';

/// Objectifs d'épargne : combien de côté, combien par mois, et le mois où la somme sera atteinte si
/// le rythme tient. Tout reste sur le téléphone.
class SavingsScreen extends StatelessWidget {
  const SavingsScreen({
    super.key,
    required this.settings,
    required this.now,
    this.suggestedCents = 0,
  });

  final SettingsController settings;
  final DateTime now;

  /// Montant mensuel proposé par les relevés, préremplit un nouvel objectif.
  final int suggestedCents;

  Future<void> _edit(BuildContext pContext, [SavingsGoal? pGoal]) async {
    final vTexts = AppLocalizations.of(pContext);
    final vName = TextEditingController(text: pGoal?.name ?? '');
    final vTarget = TextEditingController(text: _euros(pGoal?.targetCents));
    final vSaved = TextEditingController(text: _euros(pGoal?.savedCents));
    final vMonthly = TextEditingController(
      text: _euros(pGoal?.monthlyCents ?? (suggestedCents > 0 ? suggestedCents : null)),
    );
    final vOk = await showDialog<bool>(
      context: pContext,
      builder: (pDialog) => AlertDialog(
        title: Text(vTexts.savingsAdd),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const Key('goal-name'),
                controller: vName,
                decoration: InputDecoration(labelText: vTexts.savingsName),
              ),
              TextField(
                key: const Key('goal-target'),
                controller: vTarget,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: vTexts.savingsTarget),
              ),
              TextField(
                key: const Key('goal-saved'),
                controller: vSaved,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: vTexts.savingsSaved),
              ),
              TextField(
                key: const Key('goal-monthly'),
                controller: vMonthly,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: vTexts.savingsMonthly),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(pDialog).pop(false),
            child: Text(vTexts.cancel),
          ),
          FilledButton(
            key: const Key('goal-save'),
            onPressed: () => Navigator.of(pDialog).pop(true),
            child: Text(vTexts.save),
          ),
        ],
      ),
    );
    final vNameText = vName.text.trim();
    final vTargetCents = parseSignedCents(vTarget.text);
    final vSavedCents = parseSignedCents(vSaved.text) ?? 0;
    final vMonthlyCents = parseSignedCents(vMonthly.text) ?? 0;
    vName.dispose();
    vTarget.dispose();
    vSaved.dispose();
    vMonthly.dispose();
    if ((vOk ?? false) && vNameText.isNotEmpty && vTargetCents != null && vTargetCents > 0) {
      await settings.setGoal(
        SavingsGoal(
          id: pGoal?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
          name: vNameText,
          targetCents: vTargetCents,
          savedCents: vSavedCents < 0 ? 0 : vSavedCents,
          monthlyCents: vMonthlyCents < 0 ? 0 : vMonthlyCents,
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
          final vGoals = settings.goals;

          return ListView(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 88),
            children: [
              if (vGoals.isEmpty)
                Padding(padding: const EdgeInsets.all(16), child: Text(vTexts.savingsEmpty)),
              for (final vGoal in vGoals)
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
                  onTap: () => _edit(pContext, vGoal),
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
