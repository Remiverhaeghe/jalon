import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/quotes.dart';
import '../logic/real_worth.dart';

/// Les frais d'un placement : organisme, versements, frais de gestion, d'entrée et de courtage ;
/// null si on annule.
Future<HoldingCosts?> askHoldingCosts(BuildContext pContext, HoldingCosts pCosts) =>
    showDialog<HoldingCosts>(
      context: pContext,
      builder: (_) => _CostsDialog(costs: pCosts),
    );

class _CostsDialog extends StatefulWidget {
  const _CostsDialog({required this.costs});

  final HoldingCosts costs;

  @override
  State<_CostsDialog> createState() => _CostsDialogState();
}

String _euros(int pCents) =>
    pCents == 0 ? '' : (pCents / 100).toStringAsFixed(2).replaceAll('.', ',');

int _sharesMilli(String pText) {
  final vValue = double.tryParse(pText.trim().replaceAll(',', '.'));

  return vValue == null || vValue < 0 ? 0 : (vValue * 1000).round();
}

class _CostsDialogState extends State<_CostsDialog> {
  late final _org = TextEditingController(text: widget.costs.organization);
  late final _invested = TextEditingController(text: _euros(widget.costs.investedCents));
  late final _fee = TextEditingController(text: _euros(widget.costs.annualFeeBp));
  late final _entry = TextEditingController(text: _euros(widget.costs.entryFeesCents));
  late final _broker = TextEditingController(text: _euros(widget.costs.brokerageCents));
  late final _ticker = TextEditingController(text: widget.costs.ticker);
  late final _shares = TextEditingController(
    text: widget.costs.sharesMilli == 0
        ? ''
        : (widget.costs.sharesMilli / 1000).toString().replaceAll('.', ','),
  );

  @override
  void dispose() {
    _org.dispose();
    _invested.dispose();
    _fee.dispose();
    _entry.dispose();
    _broker.dispose();
    _ticker.dispose();
    _shares.dispose();
    super.dispose();
  }

  Widget _field(Key pKey, TextEditingController pController, String pLabel, {bool pText = false}) =>
      TextField(
        key: pKey,
        controller: pController,
        keyboardType: pText
            ? TextInputType.text
            : const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: pLabel),
      );

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      title: Text(vTexts.costsTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _field(const Key('costs-org'), _org, vTexts.costsOrganization, pText: true),
            _field(const Key('costs-invested'), _invested, vTexts.costsInvested),
            _field(const Key('costs-fee'), _fee, vTexts.costsAnnualFee),
            _field(const Key('costs-entry'), _entry, vTexts.costsEntry),
            _field(const Key('costs-broker'), _broker, vTexts.costsBrokerage),
            _field(const Key('costs-ticker'), _ticker, vTexts.costsTicker, pText: true),
            _field(const Key('costs-shares'), _shares, vTexts.costsShares),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(pContext), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('costs-save'),
          onPressed: () => Navigator.pop(
            pContext,
            HoldingCosts(
              holdingId: widget.costs.holdingId,
              organization: _org.text.trim(),
              investedCents: parseCents(_invested.text) ?? 0,
              annualFeeBp: parseCents(_fee.text) ?? 0,
              entryFeesCents: parseCents(_entry.text) ?? 0,
              brokerageCents: parseCents(_broker.text) ?? 0,
              ticker: isTicker(_ticker.text) ? _ticker.text.trim() : '',
              sharesMilli: _sharesMilli(_shares.text),
            ),
          ),
          child: Text(vTexts.save),
        ),
      ],
    );
  }
}
