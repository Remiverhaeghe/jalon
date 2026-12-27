import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/statement_categories.dart';
import '../logic/statement_sorting.dart';
import '../state/settings_controller.dart';
import 'figure_row.dart';

/// « À classer » : les commerçants que l'analyse ne sait pas ranger, chacun avec trois boutons
/// (virement interne, épargne, dépense) ; un choix s'applique à toutes ses lignes.
List<Widget> statementsSortSection(
  BuildContext pContext,
  AppLocalizations pTexts, {
  required List<SortCandidate> pCandidates,
  required SettingsController? pSettings,
  required VoidCallback pOnChanged,
}) {
  if (pCandidates.isEmpty || pSettings == null) {
    return const [];
  }
  final vLanguage = Localizations.localeOf(pContext).languageCode;

  Widget choice(SortCandidate pCandidate, StatementCategory pCategory, String pLabel) => ActionChip(
    key: Key('sort-${pCandidate.key}-${pCategory.name}'),
    label: Text(pLabel),
    onPressed: () async {
      await pSettings.setStatementRule(pCandidate.key, pCategory);
      pOnChanged();
    },
  );

  return [
    const SizedBox(height: 16),
    Text(
      pTexts.sortTitle(pCandidates.length),
      key: const Key('sort-title'),
      style: Theme.of(pContext).textTheme.titleMedium,
    ),
    const SizedBox(height: 8),
    for (final vCandidate in pCandidates)
      Card(
        key: Key('sort-${vCandidate.key}'),
        margin: const EdgeInsets.only(bottom: 8),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LineRow(
                label: vCandidate.label,
                value: formatMoney(vCandidate.totalCents, pLanguage: vLanguage),
                hint: pTexts.sortCount(vCandidate.count),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                children: [
                  choice(vCandidate, StatementCategory.transfer, pTexts.statementsCatTransfer),
                  choice(vCandidate, StatementCategory.savings, pTexts.statementsCatSavings),
                  choice(vCandidate, StatementCategory.other, pTexts.sortSpending),
                ],
              ),
            ],
          ),
        ),
      ),
  ];
}
