import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/income_tax.dart';
import '../logic/money.dart';
import '../state/settings_controller.dart';
import '../state/tax_notice_settings.dart';
import 'tax_history_screen.dart';
import 'figure_row.dart';

/// Estimation de l'impôt sur le revenu : revenu net imposable, parts et couple saisis, résultat
/// avec les taux moyen et marginal. Rien n'est gardé : les valeurs ne servent qu'à l'estimation.
class IncomeTaxScreen extends StatefulWidget {
  const IncomeTaxScreen({super.key, required this.settings});

  final SettingsController settings;

  @override
  State<IncomeTaxScreen> createState() => _IncomeTaxScreenState();
}

class _IncomeTaxScreenState extends State<IncomeTaxScreen> {
  final _income = TextEditingController();
  late final _parts = TextEditingController(
    text: widget.settings.taxParts > 0
        ? widget.settings.taxParts.toString().replaceAll('.', ',')
        : '',
  );
  late var _couple = widget.settings.taxParts >= 2;
  TaxEstimate? _estimate;

  @override
  void dispose() {
    _income.dispose();
    _parts.dispose();
    super.dispose();
  }

  void _compute() {
    final vIncome = parseCents(_income.text);
    final vParts = double.tryParse(_parts.text.trim().replaceAll(',', '.'));
    if (vIncome == null || vParts == null || vParts <= 0) {
      return;
    }
    setState(() => _estimate = estimateIncomeTax(vIncome, vParts, pCouple: _couple));
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vEstimate = _estimate;

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.incomeTaxTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            key: const Key('tax-income'),
            controller: _income,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: vTexts.incomeTaxIncome),
          ),
          TextField(
            key: const Key('tax-parts'),
            controller: _parts,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: vTexts.incomeTaxParts),
          ),
          SwitchListTile(
            key: const Key('tax-couple'),
            title: Text(vTexts.incomeTaxCouple),
            value: _couple,
            onChanged: (pOn) => setState(() => _couple = pOn),
          ),
          FilledButton(
            key: const Key('tax-run'),
            onPressed: _compute,
            child: Text(vTexts.incomeTaxRun),
          ),
          TextButton.icon(
            key: const Key('tax-history-open'),
            onPressed: () => Navigator.of(pContext).push(
              MaterialPageRoute<void>(builder: (_) => TaxHistoryScreen(settings: widget.settings)),
            ),
            icon: const Icon(Icons.history),
            label: Text(vTexts.taxHistoryOpen),
          ),
          if (vEstimate != null) ...[
            const SizedBox(height: 16),
            FigureRow(
              key: const Key('tax-result'),
              figures: [
                Figure(
                  label: vTexts.incomeTaxResult,
                  value: formatMoney(vEstimate.taxCents, pLanguage: vLanguage),
                ),
                Figure(
                  label: vTexts.incomeTaxAverage,
                  value:
                      '${vEstimate.averageRatePercent.toStringAsFixed(1).replaceAll('.', vLanguage == 'fr' ? ',' : '.')} %',
                ),
                Figure(
                  label: vTexts.incomeTaxMarginal,
                  value: '${vEstimate.marginalRatePercent} %',
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(vTexts.incomeTaxNote, style: Theme.of(pContext).textTheme.bodySmall),
            ),
          ],
        ],
      ),
    );
  }
}
