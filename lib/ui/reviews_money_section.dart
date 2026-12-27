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
    this.loader = _defaultLoader,
  });

  final PapersController papers;
  final SettingsController settings;

  /// Lecture des relevés rangés ; remplacée dans les tests.
  final Future<List<StatementLine>> Function(PapersController) loader;

  static Future<List<StatementLine>> _defaultLoader(PapersController pPapers) =>
      storedStatementLines(pPapers: pPapers, pMax: 12);

  @override
  State<ReviewsMoneySection> createState() => _ReviewsMoneySectionState();
}

class _ReviewsMoneySectionState extends State<ReviewsMoneySection> {
  List<StatementLine>? _lines;

  @override
  void initState() {
    super.initState();
    widget.loader(widget.papers).then((pLines) {
      if (mounted) {
        setState(() => _lines = pLines);
      }
    });
  }

  @override
  Widget build(BuildContext pContext) {
    final vLines = _lines;
    if (vLines == null || vLines.isEmpty) {
      return const SizedBox.shrink();
    }
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);
    final vRules = widget.settings.statementRules;
    final vKept = splitTransfers(vLines, pOverrides: vRules).kept;
    final vMonths = cashFlow(vKept, pOverrides: vRules);
    int sum(int Function(CashFlowMonth) pValue) =>
        vMonths.fold(0, (pTotal, pRow) => pTotal + pValue(pRow));

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(
        key: const Key('reviews-money'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FigureRow(
            title: vTexts.reviewsMoneyTitle(vMonths.length),
            figures: [
              Figure(label: vTexts.figIncome, value: money(sum((pRow) => pRow.incomeCents))),
              Figure(label: vTexts.figSpent, value: money(sum((pRow) => pRow.spentCents))),
              Figure(label: vTexts.figSaved, value: money(sum((pRow) => pRow.savedCents))),
            ],
          ),
          MoneyFlowSection(lines: vKept, overrides: vRules, initialSpan: 12),
        ],
      ),
    );
  }
}
