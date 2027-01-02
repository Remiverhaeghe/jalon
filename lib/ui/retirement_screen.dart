import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/papers.dart';
import '../logic/retirement.dart';
import '../state/papers_controller.dart';
import '../state/retirement_store.dart';
import '../state/settings_controller.dart';
import 'figure_row.dart';
import 'paper_shelf.dart';
import 'retirement_guide.dart';
import 'rights_screen.dart' show launchSource;

/// Retraite : on saisit le revenu, la pension de la simulation, les années restantes et l'épargne
/// déjà faite ; l'écran donne le taux de remplacement avec un feu, l'écart, le capital visé et le
/// versement mensuel. Tout reste sur le téléphone.
class RetirementScreen extends StatefulWidget {
  const RetirementScreen({super.key, required this.settings, this.papers, this.now, this.launcher});

  final SettingsController settings;
  final PapersController? papers;
  final DateTime? now;
  final Future<bool> Function(Uri pUri)? launcher;

  @override
  State<RetirementScreen> createState() => _RetirementScreenState();
}

class _RetirementScreenState extends State<RetirementScreen> {
  late final _income = TextEditingController(text: _initial((pPlan) => pPlan.incomeCents));
  late final _pension = TextEditingController(text: _initial((pPlan) => pPlan.pensionCents));
  DateTime get _now => widget.now ?? widget.papers?.now ?? DateTime.now();

  late final _years = TextEditingController(
    text:
        (widget.settings.retirementPlan?.yearsLeft ?? retirementYearsLeft(widget.settings, _now))
            ?.toString() ??
        '',
  );
  late final _saved = TextEditingController(text: _initial((pPlan) => pPlan.savedCents));

  String _initial(int Function(RetirementPlan) pPick) {
    final vPlan = widget.settings.retirementPlan;

    return vPlan == null ? '' : (pPick(vPlan) / 100).toStringAsFixed(0);
  }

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
              RetirementGuide(
                settings: widget.settings,
                papers: widget.papers,
                now: _now,
                launcher: widget.launcher ?? launchSource,
              ),
              if (widget.papers != null) ...[
                PaperShelf(papers: widget.papers!, kinds: const {PaperKind.pensionStatement}),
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
