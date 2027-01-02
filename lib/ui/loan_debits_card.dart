import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/loan_debits.dart';
import '../logic/loans.dart';
import '../logic/money.dart';
import '../logic/statement.dart';
import '../state/budget_alert_refresh.dart' show storedStatementLines;
import '../state/papers_controller.dart';

/// Un prélèvement de crédit vu sur les relevés, sans crédit suivi en face : la carte le dit et
/// propose d'importer le tableau d'amortissement. Les relevés ne sont relus qu'une fois.
class LoanDebitsCard extends StatefulWidget {
  const LoanDebitsCard({
    super.key,
    required this.papers,
    required this.loans,
    required this.onImport,
  });

  final PapersController papers;
  final List<Loan> loans;
  final VoidCallback onImport;

  @override
  State<LoanDebitsCard> createState() => _LoanDebitsCardState();
}

class _LoanDebitsCardState extends State<LoanDebitsCard> {
  late final Future<List<StatementLine>> _lines = storedStatementLines(pPapers: widget.papers);

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;

    return FutureBuilder<List<StatementLine>>(
      future: _lines,
      builder: (pContext, pSnapshot) {
        final vDebits = unfollowedLoanDebits(pSnapshot.data ?? const [], widget.loans);
        if (vDebits.isEmpty) {
          return const SizedBox.shrink();
        }
        final vScheme = Theme.of(pContext).colorScheme;
        final vDebit = vDebits.first;

        return Card(
          key: const Key('loan-debits'),
          margin: const EdgeInsets.fromLTRB(8, 0, 8, 8),
          child: ListTile(
            leading: Icon(Icons.search, color: vScheme.primary),
            title: Text(
              vTexts.loanDebitsTitle(formatMoney(vDebit.monthlyCents, pLanguage: vLanguage)),
            ),
            trailing: IconButton(
              key: const Key('loan-debits-import'),
              icon: const Icon(Icons.auto_awesome_outlined),
              tooltip: vTexts.loansAddImport,
              onPressed: widget.onImport,
            ),
          ),
        );
      },
    );
  }
}
