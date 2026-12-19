import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';

/// Demande l'acompte mensuel du prélèvement à la source, pré-rempli avec [pCents] ; renvoie le
/// montant en centimes (0 pour le retirer) ou null quand on renonce ou que la saisie est inutilisable.
Future<int?> askInstallment(BuildContext pContext, int pCents) => showDialog<int>(
  context: pContext,
  builder: (_) => _InstallmentDialog(cents: pCents),
);

class _InstallmentDialog extends StatefulWidget {
  const _InstallmentDialog({required this.cents});

  final int cents;

  @override
  State<_InstallmentDialog> createState() => _InstallmentDialogState();
}

class _InstallmentDialogState extends State<_InstallmentDialog> {
  late final _amount = TextEditingController(
    text: widget.cents == 0 ? '' : (widget.cents / 100).toStringAsFixed(2).replaceAll('.', ','),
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
      title: Text(vTexts.yearBudgetInstallment),
      content: TextField(
        key: const Key('installment-amount'),
        controller: _amount,
        autofocus: true,
        decoration: InputDecoration(
          labelText: vTexts.receiptAmountField,
          helperText: vTexts.yearBudgetInstallmentHelp,
          helperMaxLines: 3,
        ),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(pContext).pop(), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('installment-save'),
          onPressed: () {
            final vText = _amount.text.trim();
            final vCents = vText.isEmpty ? 0 : parseCents(vText);
            Navigator.of(pContext).pop(vCents);
          },
          child: Text(vTexts.save),
        ),
      ],
    );
  }
}
