import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/expense_matching.dart';
import '../logic/money.dart';
import '../logic/statement.dart';
import '../state/settings_controller.dart';

/// Sous le relevé : les dépenses de logement retrouvées (taxe foncière, assurance, syndic, agence)
/// et un bouton pour les noter. Absente sans logement unique ou sans dépense retrouvée.
class StatementsExpenseSection extends StatelessWidget {
  const StatementsExpenseSection({super.key, required this.lines, required this.settings});

  final List<StatementLine> lines;
  final SettingsController settings;

  @override
  Widget build(BuildContext pContext) {
    final vMatches = matchRentalExpenses(lines, settings.rental);
    if (vMatches.isEmpty) {
      return const SizedBox.shrink();
    }
    final vTexts = AppLocalizations.of(pContext);
    final vLocale = Localizations.localeOf(pContext);
    final vDate = DateFormat.yMd(vLocale.toString());

    return Card(
      key: const Key('statements-expense'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              vTexts.statementsExpenseFound(vMatches.length),
              style: Theme.of(pContext).textTheme.titleMedium,
            ),
            for (final vMatch in vMatches)
              Text(
                vTexts.statementsExpenseLine(
                  vTexts.rentalKindName(vMatch.kind.name),
                  vDate.format(vMatch.line.date),
                  formatMoney(vMatch.line.cents.abs(), pLanguage: vLocale.languageCode),
                ),
              ),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                key: const Key('statements-expense-apply'),
                onPressed: () async {
                  var vNext = settings.rental;
                  for (final vMatch in vMatches) {
                    vNext = vNext.withExpense(vMatch.expense);
                  }
                  await settings.setRental(vNext);
                },
                child: Text(vTexts.statementsExpenseApply),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
