import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/bank_fees.dart';
import '../logic/money.dart';
import '../logic/statement.dart';
import '../logic/statement_categories.dart';

/// Frais bancaires des relevés lus : total, nombre de lignes et la plus grosse, avec un rappel de
/// les négocier ou de comparer. Rien quand les relevés ne contiennent aucun frais.
class StatementsFeesSection extends StatelessWidget {
  const StatementsFeesSection({super.key, required this.lines, this.rules = const {}});

  final List<StatementLine> lines;
  final Map<String, StatementCategory> rules;

  @override
  Widget build(BuildContext pContext) {
    final vFees = bankFees(lines, pOverrides: rules);
    if (vFees.count == 0) {
      return const SizedBox.shrink();
    }
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;

    return ListTile(
      key: const Key('statements-fees'),
      leading: Icon(Icons.account_balance_wallet_outlined, color: Colors.amber.shade600),
      title: Text(
        vTexts.statementsFees(formatMoney(vFees.totalCents, pLanguage: vLanguage), vFees.count),
      ),
      subtitle: Text(
        vTexts.statementsFeesHint(
          formatMoney(bankFeesPerYear(lines, pOverrides: rules), pLanguage: vLanguage),
        ),
      ),
    );
  }
}
