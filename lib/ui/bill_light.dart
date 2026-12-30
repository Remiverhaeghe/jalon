import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/papers.dart';
import '../state/energy_cheque_store.dart';
import '../state/settings_controller.dart';

/// Pastille d'une facture contrôlée : verte quand tous les montants concordent, orange sinon ;
/// rien tant que la facture n'a pas été contrôlée.
Widget? billLight(AppLocalizations pTexts, Paper pPaper, SettingsController? pSettings) {
  final vOk = pSettings?.chequeBook.checks[pPaper.id];
  if (vOk == null) {
    return null;
  }

  return Tooltip(
    message: vOk ? pTexts.billCheckedOk : pTexts.billCheckedBad,
    child: Icon(
      vOk ? Icons.verified_outlined : Icons.warning_amber_outlined,
      key: Key('bill-light-${pPaper.id}'),
      color: vOk ? Colors.green : Colors.orange,
    ),
  );
}
