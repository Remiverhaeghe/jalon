import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/custom_categories.dart';
import '../logic/item.dart';
import '../logic/budget_plan.dart';
import '../logic/money.dart';
import '../logic/statement.dart';
import '../logic/statement_categories.dart';
import '../logic/statement_item.dart';
import '../logic/statement_recurring.dart';
import '../logic/statement_review.dart';
import '../state/items_controller.dart';
import '../state/settings_controller.dart';
import 'custom_category_dialog.dart';
import 'category_icon.dart';
import 'figure_row.dart';
import 'section_title.dart';

/// Les blocs de résultat de l'écran Relevés, calculés d'après les lignes déjà lues.
class StatementsSections {
  const StatementsSections({
    required this.lines,
    required this.skipped,
    required this.checked,
    required this.failed,
    required this.items,
    required this.settings,
    required this.added,
    required this.onAdd,
    required this.onChanged,
  });

  final List<StatementLine> lines;
  final int skipped;
  final int checked;
  final int failed;
  final ItemsController items;
  final SettingsController? settings;
  final Set<String> added;
  final Future<void> Function(DetectedSubscription) onAdd;
  final VoidCallback onChanged;

  static String categoryName(AppLocalizations pTexts, StatementCategory pCategory) =>
      switch (pCategory) {
        StatementCategory.income => pTexts.statementsCatIncome,
        StatementCategory.housing => pTexts.statementsCatHousing,
        StatementCategory.bills => pTexts.statementsCatBills,
        StatementCategory.groceries => pTexts.statementsCatGroceries,
        StatementCategory.transport => pTexts.statementsCatTransport,
        StatementCategory.health => pTexts.statementsCatHealth,
        StatementCategory.leisure => pTexts.statementsCatLeisure,
        StatementCategory.shopping => pTexts.statementsCatShopping,
        StatementCategory.cash => pTexts.statementsCatCash,
        StatementCategory.savings => pTexts.statementsCatSavings,
        StatementCategory.transfer => pTexts.statementsCatTransfer,
        StatementCategory.fees => pTexts.statementsCatFees,
        StatementCategory.other => pTexts.statementsCatOther,
        StatementCategory.custom1 ||
        StatementCategory.custom2 ||
        StatementCategory.custom3 ||
        StatementCategory.custom4 ||
        StatementCategory.custom5 ||
        StatementCategory.custom6 => customCategoryName(pCategory) ?? pTexts.statementsCatCustom,
      };

  static String _period(AppLocalizations pTexts, BillingPeriod pPeriod) => switch (pPeriod) {
    BillingPeriod.monthly => pTexts.periodMonthly,
    BillingPeriod.quarterly => pTexts.periodQuarterly,
    BillingPeriod.yearly => pTexts.periodYearly,
  };

  List<Widget> build(BuildContext pContext, AppLocalizations pTexts) {
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vDay = DateFormat.yMd(vLanguage);
    final vMonthName = DateFormat.yMMMM(vLanguage);
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);
    final vRules = settings?.statementRules ?? const <String, StatementCategory>{};
    final vBudgets = settings?.statementBudgets ?? const <StatementCategory, int>{};
    final vDates = lines.map((pLine) => pLine.date).toList()..sort();
    final vLastMonth = monthOf(vDates.last);
    final vSpent = spendingByCategory(lines, pOverrides: vRules);
    final vRows = vSpent.entries.toList()..sort((pA, pB) => pB.value.compareTo(pA.value));
    final vTotalSpent = vSpent.values.fold(0, (pSum, pValue) => pSum + pValue);
    final vFound = detectSubscriptions(lines, pOverrides: vRules);
    final vByMonth = spendingByMonth(lines, pOverrides: vRules);
    final vLeft = leftToLive(lines, vFound, vLastMonth);
    final vStatuses = {
      for (final vStatus in budgetStatuses(lines, vBudgets, vLastMonth, pOverrides: vRules))
        vStatus.category: vStatus,
    };
    final vCarry = budgetCarry(lines, vBudgets, vLastMonth, pOverrides: vRules);
    final vUnseen = unseenSubscriptions(items.items, lines);
    final vLoans = detectedLoans(vFound);
    final vDuplicates = duplicateCharges(lines);
    final vToSort = _toSort(vRules);

    return [
      const SizedBox(height: 16),
      Text(
        pTexts.statementsSummary(
          lines.length,
          skipped,
          vDay.format(vDates.first),
          vDay.format(vDates.last),
        ),
      ),
      if (checked > 0)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(failed == 0 ? pTexts.statementsCheckOk : pTexts.statementsCheckBad),
        ),
      const SizedBox(height: 8),
      FigureRow(
        figures: [
          Figure(
            label: pTexts.figIncome,
            value: money(incomeCents(lines, pOverrides: vRules)),
          ),
          Figure(label: pTexts.figSpent, value: money(vTotalSpent)),
        ],
      ),
      FigureRow(
        title: vMonthName.format(vLastMonth),
        figures: [
          Figure(label: pTexts.figIncome, value: money(vLeft.incomeCents)),
          Figure(label: pTexts.figFixedPayments, value: money(vLeft.fixedCents)),
          Figure(label: pTexts.figLeft, value: money(vLeft.leftCents)),
        ],
      ),
      const SizedBox(height: 16),
      sectionTitle(pContext, Icons.donut_small_outlined, pTexts.statementsByCategory),
      for (final vRow in vRows)
        _categoryRow(pContext, pTexts, vRow, vTotalSpent, vStatuses, money, vCarry, vLastMonth),
      if (vByMonth.length < 2)
        Padding(padding: const EdgeInsets.only(top: 8), child: Text(pTexts.statementsOneMonth))
      else ...[
        const SizedBox(height: 16),
        sectionTitle(pContext, Icons.calendar_month_outlined, pTexts.statementsMonths),
        for (final vEntry in vByMonth.entries)
          LineRow(
            label: vMonthName.format(vEntry.key),
            value: money(vEntry.value.values.fold(0, (pSum, pValue) => pSum + pValue)),
          ),
      ],
      const SizedBox(height: 16),
      sectionTitle(pContext, Icons.event_repeat_outlined, pTexts.statementsRecurring),
      if (vFound.isEmpty) Text(pTexts.statementsRecurringNone),
      for (final vSub in vFound) _subscription(pTexts, vSub, money, vDay),
      if (vUnseen.isNotEmpty) ...[
        const SizedBox(height: 16),
        sectionTitle(pContext, Icons.visibility_off_outlined, pTexts.statementsUnseen),
        Text(pTexts.statementsUnseenBody),
        for (final vItem in vUnseen) Text('• ${vItem.name}'),
      ],
      if (vLoans.isNotEmpty) ...[
        const SizedBox(height: 16),
        sectionTitle(pContext, Icons.account_balance_outlined, pTexts.statementsLoans),
        for (final vLoan in vLoans)
          LineRow(
            label: nameFromKey(vLoan.key),
            value: pTexts.figPerMonth(
              money(vLoan.period == BillingPeriod.monthly ? vLoan.cents : vLoan.yearlyCents ~/ 12),
            ),
          ),
      ],
      if (vDuplicates.isNotEmpty) ...[
        const SizedBox(height: 16),
        sectionTitle(pContext, Icons.content_copy_outlined, pTexts.statementsDuplicates),
        for (final vDuplicate in vDuplicates)
          LineRow(
            label: nameFromKey(merchantKey(vDuplicate.first.label)),
            value: money(-vDuplicate.first.cents),
            hint: pTexts.figTwoDates(
              vDay.format(vDuplicate.first.date),
              vDay.format(vDuplicate.second.date),
            ),
          ),
      ],
      if (settings != null && vToSort.isNotEmpty) ...[
        const SizedBox(height: 16),
        sectionTitle(pContext, Icons.sort_outlined, pTexts.statementsToSort),
        Text(pTexts.statementsToSortHint),
        for (final vKey in vToSort)
          ListTile(
            key: Key('sort-$vKey'),
            contentPadding: EdgeInsets.zero,
            title: Text(nameFromKey(vKey)),
            onTap: () => _pickCategory(pContext, pTexts, vKey),
          ),
      ],
    ];
  }

  /// Commerçants qui n'ont trouvé aucune famille, les plus dépensiers d'abord (cinq au plus).
  List<String> _toSort(Map<String, StatementCategory> pRules) {
    final vTotals = <String, int>{};
    for (final vLine in lines) {
      if (vLine.cents >= 0) {
        continue;
      }
      final vKey = merchantKey(vLine.label);
      if (vKey.isNotEmpty &&
          categorize(vLine.label, vLine.cents, pOverrides: pRules) == StatementCategory.other) {
        vTotals[vKey] = (vTotals[vKey] ?? 0) - vLine.cents;
      }
    }
    final vKeys = vTotals.keys.toList()..sort((pA, pB) => vTotals[pB]!.compareTo(vTotals[pA]!));

    return vKeys.take(5).toList();
  }

  Future<void> _pickCategory(BuildContext pContext, AppLocalizations pTexts, String pKey) async {
    final vSettings = settings;
    if (vSettings == null) {
      return;
    }
    final vChosen = await showDialog<StatementCategory?>(
      context: pContext,
      builder: (pDialog) => SimpleDialog(
        title: Text(pTexts.statementsPickCategory),
        children: [
          for (final vCategory in StatementCategory.values)
            if (!vCategory.isCustom || customCategoryName(vCategory) != null)
              SimpleDialogOption(
                key: Key('category-${vCategory.name}'),
                onPressed: () => Navigator.of(pDialog).pop(vCategory),
                child: Row(
                  children: [
                    Icon(categoryIcon(vCategory), size: 20),
                    const SizedBox(width: 8),
                    Expanded(child: Text(categoryName(pTexts, vCategory))),
                    if (vCategory.isCustom)
                      IconButton(
                        key: Key('edit-${vCategory.name}'),
                        tooltip: pTexts.customCategoryEdit,
                        icon: const Icon(Icons.edit_outlined, size: 20),
                        onPressed: () async {
                          await askCustomCategory(pDialog, vSettings, vCategory);
                          if (pDialog.mounted) {
                            Navigator.of(pDialog).pop();
                          }
                          onChanged();
                        },
                      ),
                  ],
                ),
              ),
          if (freeCustomSlot(vSettings.customCategories) case final StatementCategory vFree)
            SimpleDialogOption(
              key: const Key('category-new'),
              onPressed: () async {
                final vMade = await askCustomCategory(pDialog, vSettings, vFree);
                if (pDialog.mounted) {
                  Navigator.of(pDialog).pop(vMade ? vFree : null);
                }
              },
              child: Row(
                children: [
                  const Icon(Icons.add, size: 20),
                  const SizedBox(width: 8),
                  Text(pTexts.customCategoryNew),
                ],
              ),
            ),
        ],
      ),
    );
    if (vChosen != null) {
      await vSettings.setStatementRule(pKey, vChosen);
      onChanged();
    }
  }

  Future<void> _askBudget(
    BuildContext pContext,
    AppLocalizations pTexts,
    StatementCategory pCategory,
    int? pSuggestedCents,
  ) async {
    final vSettings = settings;
    if (vSettings == null) {
      return;
    }
    final vField = TextEditingController(
      text: pSuggestedCents == null ? '' : (pSuggestedCents / 100).toStringAsFixed(0),
    );
    final vText = await showDialog<String>(
      context: pContext,
      builder: (pDialog) => AlertDialog(
        title: Text(pTexts.statementsBudgetSet),
        content: TextField(
          key: const Key('budget-field'),
          controller: vField,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: pTexts.statementsBudgetAmount,
            helperText: pSuggestedCents == null
                ? null
                : pTexts.statementsBudgetSuggested(
                    formatMoney(
                      pSuggestedCents,
                      pLanguage: Localizations.localeOf(pContext).languageCode,
                    ),
                  ),
          ),
        ),
        actions: [
          TextButton(
            key: const Key('budget-save'),
            onPressed: () => Navigator.of(pDialog).pop(vField.text),
            child: Text(pTexts.statementsBudgetSave),
          ),
        ],
      ),
    );
    if (vText == null) {
      return;
    }
    final vCents = parseCents(vText);
    await vSettings.setStatementBudget(pCategory, vCents);
    onChanged();
  }

  Widget _categoryRow(
    BuildContext pContext,
    AppLocalizations pTexts,
    MapEntry<StatementCategory, int> pRow,
    int pTotal,
    Map<StatementCategory, BudgetStatus> pStatuses,
    String Function(int) pMoney,
    Map<StatementCategory, int> pCarry,
    DateTime pLastMonth,
  ) {
    final vStatus = pStatuses[pRow.key];
    final vColor = vStatus != null && vStatus.over ? Theme.of(pContext).colorScheme.error : null;

    return InkWell(
      key: Key('category-row-${pRow.key.name}'),
      onTap: settings == null
          ? null
          : () => _askBudget(
              pContext,
              pTexts,
              pRow.key,
              suggestedLimit(
                lines,
                pRow.key,
                pLastMonth,
                pOverrides: settings?.statementRules ?? const {},
              ),
            ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(categoryIcon(pRow.key), size: 18, color: vColor),
                const SizedBox(width: 6),
                Expanded(child: Text('${categoryName(pTexts, pRow.key)} · ${pMoney(pRow.value)}')),
              ],
            ),
            LinearProgressIndicator(value: pTotal == 0 ? 0 : pRow.value / pTotal, color: vColor),
            if (vStatus != null)
              Text(
                pTexts.statementsBudgetLine(
                  pMoney(vStatus.limitCents),
                  (vStatus.ratio * 100).round(),
                ),
                style: TextStyle(color: vColor),
              ),
            if (pCarry[pRow.key] case final int vCarried)
              Text(
                pTexts.statementsBudgetCarry(pMoney(vCarried)),
                key: Key('budget-carry-${pRow.key.name}'),
                style: Theme.of(pContext).textTheme.bodySmall,
              ),
          ],
        ),
      ),
    );
  }

  Widget _subscription(
    AppLocalizations pTexts,
    DetectedSubscription pSub,
    String Function(int) pMoney,
    DateFormat pFormat,
  ) {
    final vMatch = matchingItem(pSub, items.items);
    final vAdded = added.contains(pSub.id);
    final vBefore = pSub.previousCents;
    final vNoted = vMatch?.amountCents;
    final vLines = [
      pTexts.statementsRecurringRow(
        pMoney(pSub.cents),
        _period(pTexts, pSub.period),
        pFormat.format(pSub.next),
      ),
      if (vBefore != null) pTexts.statementsRecurringBefore(pMoney(vBefore)),
      if (vNoted != null && (pSub.cents - vNoted).abs() * 100 > vNoted)
        pTexts.statementsDrift(pMoney(vNoted), pMoney(pSub.cents)),
    ];

    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(nameFromKey(pSub.key)),
      subtitle: Text(vLines.join('\n')),
      trailing: vMatch != null || vAdded
          ? Text(vAdded ? pTexts.statementsAdded : pTexts.statementsTracked)
          : TextButton(
              key: Key('add-${pSub.id}'),
              onPressed: () => onAdd(pSub),
              child: Text(pTexts.statementsAdd),
            ),
    );
  }
}
