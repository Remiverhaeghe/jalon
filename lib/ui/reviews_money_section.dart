import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/cash_flow.dart';
import '../logic/money.dart';
import '../logic/statement.dart';
import '../logic/statement_transfers.dart';
import '../state/budget_alert_refresh.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';
import 'figure_row.dart';
import 'money_flow_section.dart';

/// Argent des douze derniers mois, tiré des relevés rangés dans les dossiers : entrées, sorties,
/// épargné, puis où part l'argent. Rien n'apparaît sans relevé lisible.
class ReviewsMoneySection extends StatefulWidget {
  const ReviewsMoneySection({
    super.key,
    required this.papers,
    required this.settings,
    this.accountsLoader = _defaultLoader,
  });

  final PapersController papers;
  final SettingsController settings;

  /// Lecture des relevés rangés, compte par compte ; remplacée dans les tests.
  final Future<List<StatementAccount>> Function(PapersController) accountsLoader;

  static Future<List<StatementAccount>> _defaultLoader(PapersController pPapers) =>
      storedStatementAccounts(pPapers: pPapers, pMax: 12);

  @override
  State<ReviewsMoneySection> createState() => _ReviewsMoneySectionState();
}

class _ReviewsMoneySectionState extends State<ReviewsMoneySection> {
  List<StatementAccount>? _accounts;

  @override
  void initState() {
    super.initState();
    widget.accountsLoader(widget.papers).then((pAccounts) {
      if (mounted) {
        setState(() => _accounts = pAccounts);
      }
    });
  }

  @override
  Widget build(BuildContext pContext) {
    final vView = widget.settings.profileView;
    final vAccounts = [
      for (final vAccount in _accounts ?? const <StatementAccount>[])
        if (vView.shows(vAccount.ownerId)) vAccount,
    ];
    if (vAccounts.isEmpty) {
      return const SizedBox.shrink();
    }
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);
    final vRules = widget.settings.statementRules;
    // Les virements entre ses comptes se repèrent sur l'ensemble, puis chaque compte garde les siens.
    final vKept = splitTransfers([
      for (final vAccount in vAccounts) ...vAccount.lines,
    ], pOverrides: vRules).kept;
    final vKeptSet = Set<StatementLine>.identity()..addAll(vKept);
    FigureRow row(String pTitle, List<StatementLine> pLines) {
      final vMonths = cashFlow(pLines, pOverrides: vRules);
      int sum(int Function(CashFlowMonth) pValue) =>
          vMonths.fold(0, (pTotal, pRow) => pTotal + pValue(pRow));

      return FigureRow(
        title: pTitle,
        figures: [
          Figure(label: vTexts.figIncome, value: money(sum((pRow) => pRow.incomeCents))),
          Figure(label: vTexts.figSpent, value: money(sum((pRow) => pRow.spentCents))),
          Figure(label: vTexts.figSaved, value: money(sum((pRow) => pRow.savedCents))),
        ],
      );
    }

    final vAllMonths = cashFlow(vKept, pOverrides: vRules).length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(
        key: const Key('reviews-money'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (vAccounts.length > 1)
            for (final vAccount in vAccounts)
              Padding(
                key: Key('reviews-account-${vAccount.label}'),
                padding: const EdgeInsets.only(bottom: 8),
                child: row(vAccount.label, [
                  for (final vLine in vAccount.lines)
                    if (vKeptSet.contains(vLine)) vLine,
                ]),
              ),
          row(
            vAccounts.length > 1
                ? vTexts.reviewsMoneyAll(vAllMonths)
                : vTexts.reviewsMoneyTitle(vAllMonths),
            vKept,
          ),
          MoneyFlowSection(lines: vKept, overrides: vRules, initialSpan: 12),
        ],
      ),
    );
  }
}
