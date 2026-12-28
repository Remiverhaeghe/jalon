import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/retirement.dart';
import '../logic/career_reader.dart';
import '../state/career_store.dart';
import '../state/pension_store.dart';
import '../state/retirement_store.dart';
import '../state/settings_controller.dart';
import 'figure_row.dart';

/// Retraite : on saisit le revenu, la pension de la simulation, les années restantes et l'épargne
/// déjà faite ; l'écran donne le taux de remplacement avec un feu, l'écart, le capital visé et le
/// versement mensuel. Tout reste sur le téléphone.
class RetirementScreen extends StatefulWidget {
  const RetirementScreen({super.key, required this.settings});

  final SettingsController settings;

  @override
  State<RetirementScreen> createState() => _RetirementScreenState();
}

class _RetirementScreenState extends State<RetirementScreen> {
  late final _income = TextEditingController(text: _initial((pPlan) => pPlan.incomeCents));
  late final _pension = TextEditingController(text: _initial((pPlan) => pPlan.pensionCents));
  late final _years = TextEditingController(
    text: widget.settings.retirementPlan?.yearsLeft.toString() ?? '',
  );
  late final _saved = TextEditingController(text: _initial((pPlan) => pPlan.savedCents));

  String _initial(int Function(RetirementPlan) pPick) {
    final vPlan = widget.settings.retirementPlan;

    return vPlan == null ? '' : (pPick(vPlan) / 100).toStringAsFixed(0);
  }

  String _points(int pCenti) => (pCenti / 100).toStringAsFixed(2).replaceAll('.', ',');

  @override
  void dispose() {
    _income.dispose();
    _pension.dispose();
    _years.dispose();
    _saved.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final vIncome = parseCents(_income.text);
    final vPension = parseCents(_pension.text);
    final vYears = int.tryParse(_years.text.trim());
    final vSaved = _saved.text.trim().isEmpty ? 0 : parseCents(_saved.text);
    if (vIncome == null || vPension == null || vYears == null || vYears < 0 || vSaved == null) {
      return;
    }
    await widget.settings.setRetirementPlan(
      RetirementPlan(
        incomeCents: vIncome,
        pensionCents: vPension,
        yearsLeft: vYears,
        savedCents: vSaved,
      ),
    );
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);

    Widget field(Key pKey, TextEditingController pController, String pLabel) => TextField(
      key: pKey,
      controller: pController,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: pLabel),
    );

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.retirementTitle)),
      body: ListenableBuilder(
        listenable: widget.settings,
        builder: (pBuilder, _) {
          final vPlan = widget.settings.retirementPlan;
          final vOutlook = vPlan == null ? null : retirementOutlook(vPlan);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (widget.settings.careerStatement case final CareerStatement vCareer)
                if (vCareer.required != null && vCareer.recorded != null) ...[
                  ListTile(
                    key: const Key('retirement-career'),
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.timeline),
                    title: Text(vTexts.retirementCareer(vCareer.recorded!, vCareer.required!)),
                    trailing: vCareer.pointsCenti == null
                        ? null
                        : Text(vTexts.retirementPoints(_points(vCareer.pointsCenti!))),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: LinearProgressIndicator(
                        value: (vCareer.recorded! / vCareer.required!).clamp(0.0, 1.0).toDouble(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              if (widget.settings.pensionScenarios.isNotEmpty) ...[
                Text(vTexts.retirementScenarios, style: Theme.of(pContext).textTheme.labelLarge),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final vScenario in widget.settings.pensionScenarios)
                      ActionChip(
                        key: Key('retirement-scenario-${vScenario.age}'),
                        label: Text(
                          vTexts.retirementScenario(vScenario.age, money(vScenario.grossCents)),
                        ),
                        onPressed: () => setState(() {
                          _pension.text = (vScenario.grossCents / 100).toStringAsFixed(0);
                          if (vScenario.yearsLeft case final int vYears) {
                            _years.text = vYears.toString();
                          }
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              field(const Key('retirement-income'), _income, vTexts.retirementIncome),
              field(const Key('retirement-pension'), _pension, vTexts.retirementPension),
              field(const Key('retirement-years'), _years, vTexts.retirementYears),
              field(const Key('retirement-saved'), _saved, vTexts.retirementSaved),
              const SizedBox(height: 12),
              FilledButton(
                key: const Key('retirement-save'),
                onPressed: _save,
                child: Text(vTexts.save),
              ),
              if (vPlan != null && vOutlook != null) ...[
                const SizedBox(height: 16),
                ListTile(
                  key: const Key('retirement-light'),
                  leading: Icon(
                    Icons.circle,
                    key: Key(
                      'retirement-light-${replacementLight(vOutlook, vPlan.targetPercent).name}',
                    ),
                    color: switch (replacementLight(vOutlook, vPlan.targetPercent)) {
                      ReplacementLight.good => Colors.green.shade400,
                      ReplacementLight.watch => Colors.amber.shade600,
                      ReplacementLight.bad => Theme.of(pContext).colorScheme.error,
                    },
                  ),
                  title: Text(vTexts.retirementReplacement(vOutlook.replacementPercent)),
                ),
                FigureRow(
                  key: const Key('retirement-figures'),
                  figures: [
                    Figure(label: vTexts.retirementGap, value: money(vOutlook.gapCents)),
                    Figure(label: vTexts.retirementCapital, value: money(vOutlook.capitalCents)),
                  ],
                ),
                FigureRow(
                  key: const Key('retirement-saving'),
                  figures: [
                    Figure(
                      label: vTexts.retirementMonthly,
                      value: money(vOutlook.monthlySavingCents),
                    ),
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
