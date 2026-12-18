import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';

/// Une promotion à noter : le prix d'après et le nombre de mois qu'elle dure encore.
typedef PromoChoice = ({int nextCents, int months});

/// Demande le prix après la promotion et sa durée en mois ; null quand on renonce ou que la saisie
/// n'est pas utilisable.
Future<PromoChoice?> askPromo(BuildContext pContext) =>
    showDialog<PromoChoice>(context: pContext, builder: (_) => const _PromoDialog());

class _PromoDialog extends StatefulWidget {
  const _PromoDialog();

  @override
  State<_PromoDialog> createState() => _PromoDialogState();
}

class _PromoDialogState extends State<_PromoDialog> {
  final _price = TextEditingController();
  final _months = TextEditingController();

  @override
  void dispose() {
    _price.dispose();
    _months.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      title: Text(vTexts.promoTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('promo-next'),
            controller: _price,
            decoration: InputDecoration(labelText: vTexts.promoNextField),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          TextField(
            key: const Key('promo-months'),
            controller: _months,
            decoration: InputDecoration(labelText: vTexts.promoMonthsField),
            keyboardType: TextInputType.number,
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(pContext).pop(), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('promo-save'),
          onPressed: () {
            final vCents = parseCents(_price.text);
            final vMonths = int.tryParse(_months.text.trim());
            final vOk = vCents != null && vCents > 0 && vMonths != null && vMonths > 0;
            Navigator.of(pContext).pop(vOk ? (nextCents: vCents, months: vMonths) : null);
          },
          child: Text(vTexts.save),
        ),
      ],
    );
  }
}
