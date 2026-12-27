import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/statement_transfers.dart';
import 'figure_row.dart';

/// Virements entre ses comptes (écartés des revenus et des dépenses) et épargne nette : deux
/// chiffres, rien quand il n'y a ni l'un ni l'autre.
List<Widget> statementsTransfersSection(
  BuildContext pContext,
  AppLocalizations pTexts, {
  required TransferSplit pSplit,
}) {
  if (pSplit.movedCents == 0 && pSplit.savedCents == 0) {
    return const [];
  }
  final vLanguage = Localizations.localeOf(pContext).languageCode;
  String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);

  return [
    const SizedBox(height: 8),
    FigureRow(
      key: const Key('statements-transfers'),
      figures: [
        if (pSplit.movedCents > 0)
          Figure(label: pTexts.figTransfers, value: money(pSplit.movedCents)),
        if (pSplit.savedCents != 0) Figure(label: pTexts.figSaved, value: money(pSplit.savedCents)),
      ],
    ),
  ];
}
