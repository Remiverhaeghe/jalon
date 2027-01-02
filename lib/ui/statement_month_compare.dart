import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/statement.dart';
import '../logic/statement_review.dart';
import '../logic/month_compare.dart';
import '../logic/statement_categories.dart';
import 'category_icon.dart';
import 'statements_sections.dart';

/// Deux mois choisis sur la frise, côte à côte : pour chaque famille, les deux montants et l'écart
/// (rouge quand on dépense plus, vert quand on dépense moins).
class StatementMonthCompare extends StatelessWidget {
  const StatementMonthCompare({
    super.key,
    required this.first,
    required this.second,
    required this.firstSpending,
    required this.secondSpending,
  });

  /// Compare deux mois choisis ([pMonths], exactement deux) dans les lignes des relevés.
  factory StatementMonthCompare.of({
    required List<StatementLine> lines,
    required Set<DateTime> months,
    required Map<String, StatementCategory> rules,
  }) {
    final vSorted = months.toList()..sort();
    final vByMonth = spendingByMonth(lines, pOverrides: rules);

    return StatementMonthCompare(
      first: vSorted.first,
      second: vSorted.last,
      firstSpending: vByMonth[vSorted.first] ?? const {},
      secondSpending: vByMonth[vSorted.last] ?? const {},
    );
  }

  final DateTime first;
  final DateTime second;
  final Map<StatementCategory, int> firstSpending;
  final Map<StatementCategory, int> secondSpending;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLocale = Localizations.localeOf(pContext);
    final vFormat = DateFormat('MMM yy', vLocale.toString());
    String money(int pCents) => formatMoney(pCents, pLanguage: vLocale.languageCode);
    final vRows = compareMonths(firstSpending, secondSpending);
    final vScheme = Theme.of(pContext).colorScheme;

    return Card(
      key: const Key('statements-compare'),
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                const Spacer(flex: 3),
                Expanded(flex: 2, child: Text(vFormat.format(first), textAlign: TextAlign.end)),
                Expanded(flex: 2, child: Text(vFormat.format(second), textAlign: TextAlign.end)),
                const Expanded(flex: 2, child: SizedBox.shrink()),
              ],
            ),
            for (final vRow in vRows)
              Padding(
                key: Key('compare-${vRow.category.name}'),
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Row(
                        children: [
                          Icon(categoryIcon(vRow.category), size: 18),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              StatementsSections.categoryName(vTexts, vRow.category),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(money(vRow.firstCents), textAlign: TextAlign.end),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(money(vRow.secondCents), textAlign: TextAlign.end),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        '${vRow.delta > 0 ? '+' : ''}${money(vRow.delta)}',
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: vRow.delta > 0
                              ? vScheme.error
                              : vRow.delta < 0
                              ? Colors.green.shade400
                              : null,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
