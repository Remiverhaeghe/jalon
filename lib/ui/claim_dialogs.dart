import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';

/// Un soin à noter : ce que c'est, qui est soigné et le montant avancé.
typedef ClaimChoice = ({String label, String who, int paidCents});

/// Demande un soin à suivre ; null quand on renonce ou que la saisie est inutilisable.
Future<ClaimChoice?> askClaim(BuildContext pContext) =>
    showDialog<ClaimChoice>(context: pContext, builder: (_) => const _ClaimDialog());

class _ClaimDialog extends StatefulWidget {
  const _ClaimDialog();

  @override
  State<_ClaimDialog> createState() => _ClaimDialogState();
}

class _ClaimDialogState extends State<_ClaimDialog> {
  final _label = TextEditingController();
  final _who = TextEditingController();
  final _paid = TextEditingController();

  @override
  void dispose() {
    _label.dispose();
    _who.dispose();
    _paid.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      title: Text(vTexts.claimAdd),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('claim-label'),
            controller: _label,
            decoration: InputDecoration(labelText: vTexts.claimLabelField),
          ),
          TextField(
            key: const Key('claim-who'),
            controller: _who,
            decoration: InputDecoration(labelText: vTexts.claimWhoField),
          ),
          TextField(
            key: const Key('claim-paid'),
            controller: _paid,
            decoration: InputDecoration(labelText: vTexts.claimPaidField),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(pContext).pop(), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('claim-save'),
          onPressed: () {
            final vLabel = _label.text.trim();
            final vCents = parseCents(_paid.text);
            Navigator.of(pContext).pop(
              vLabel.isEmpty || vCents == null || vCents <= 0
                  ? null
                  : (label: vLabel, who: _who.text.trim(), paidCents: vCents),
            );
          },
          child: Text(vTexts.save),
        ),
      ],
    );
  }
}

/// Demande le total remboursé (Sécu et mutuelle) ; null quand on renonce ou que la saisie est
/// inutilisable.
Future<int?> askRefund(BuildContext pContext) =>
    showDialog<int>(context: pContext, builder: (_) => const _RefundDialog());

class _RefundDialog extends StatefulWidget {
  const _RefundDialog();

  @override
  State<_RefundDialog> createState() => _RefundDialogState();
}

class _RefundDialogState extends State<_RefundDialog> {
  final _amount = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      title: Text(vTexts.claimRefundTitle),
      content: TextField(
        key: const Key('claim-refunded'),
        controller: _amount,
        decoration: InputDecoration(labelText: vTexts.claimRefundField),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(pContext).pop(), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('claim-refund-save'),
          onPressed: () => Navigator.of(pContext).pop(parseCents(_amount.text)),
          child: Text(vTexts.save),
        ),
      ],
    );
  }
}
