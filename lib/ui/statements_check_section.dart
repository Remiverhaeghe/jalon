import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/statement.dart';
import '../logic/statement_check.dart';

/// Contrôle des relevés lus : un feu et une ligne seulement quand quelque chose cloche (doublons
/// possibles, mois sans relevé). Absent quand tout est en ordre.
List<Widget> statementsCheckSection(
  BuildContext pContext,
  AppLocalizations pTexts, {
  required List<StatementLine> pLines,
}) {
  final vCheck = checkStatements(pLines);
  if (vCheck == null || vCheck.ok) {
    return const [];
  }
  final vLocale = Localizations.localeOf(pContext).toString();
  final vFormat = DateFormat.yMMM(vLocale);

  return [
    const SizedBox(height: 16),
    Card(
      key: const Key('statements-check'),
      child: Column(
        children: [
          if (vCheck.duplicates > 0)
            ListTile(
              key: const Key('check-duplicates'),
              leading: Icon(Icons.circle, color: Colors.amber.shade600),
              title: Text(pTexts.checkDuplicates(vCheck.duplicates)),
            ),
          if (vCheck.missingMonths.isNotEmpty)
            ListTile(
              key: const Key('check-missing'),
              leading: Icon(Icons.circle, color: Colors.amber.shade600),
              title: Text(
                pTexts.checkMissingMonths(vCheck.missingMonths.map(vFormat.format).join(', ')),
              ),
            ),
        ],
      ),
    ),
  ];
}
