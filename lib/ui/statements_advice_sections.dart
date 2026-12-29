import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/declarations.dart';
import '../logic/money.dart';
import '../logic/quarterly.dart';
import '../logic/statement.dart';
import '../logic/statement_advice.dart';
import '../logic/statement_budget.dart';
import '../logic/statement_categories.dart';
import '../state/settings_controller.dart';
import 'statements_sections.dart';
import 'expandable_text.dart';
import 'figure_row.dart';
import 'section_title.dart';

/// Les pistes d'après les relevés et l'aide à la déclaration trimestrielle de ressources, en bas
/// de l'écran Relevés.
List<Widget> statementsAdviceSections(
  BuildContext pContext,
  AppLocalizations pTexts, {
  required List<StatementLine> pLines,
  required Map<String, StatementCategory> pRules,
  required DateTime pNow,
  SettingsController? pSettings,
  VoidCallback? pOnChanged,
}) {
  final vLanguage = Localizations.localeOf(pContext).languageCode;
  final vMonthName = DateFormat.yMMMM(vLanguage);
  String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);
  final vAdvice = buildAdvice(pLines, pOverrides: pRules);
  final vQuarter = quarterSummary(pLines, pNow, pOverrides: pRules);
  final vDeclarations = pSettings?.declarations ?? const <DeclarationRecord>[];
  final vFirstMonth = vQuarter.months.first;
  final vNoted = vDeclarations.any((pRecord) => pRecord.firstMonth == vFirstMonth);
  final vDay = DateFormat.yMd(vLanguage);

  String text(Advice pAdvice) => switch (pAdvice.kind) {
    AdviceKind.overspend => pTexts.adviceOverspend(money(pAdvice.first), money(pAdvice.second)),
    AdviceKind.decliningMonths => pTexts.adviceDeclining(money(pAdvice.first)),
    AdviceKind.thinMargin => pTexts.adviceThinMargin(
      pAdvice.first.toString(),
      money(pAdvice.second),
    ),
    AdviceKind.fees => pTexts.adviceFees(money(pAdvice.first)),
    AdviceKind.manyRecurring => pTexts.adviceRecurring(
      pAdvice.first.toString(),
      money(pAdvice.second),
    ),
    AdviceKind.cashHigh => pTexts.adviceCash(pAdvice.first.toString()),
    AdviceKind.topCategory => pTexts.adviceTop(
      StatementsSections.categoryName(pTexts, pAdvice.category ?? StatementCategory.other),
      pAdvice.first.toString(),
      money(pAdvice.second),
    ),
  };

  (String, String) tag(Advice pAdvice) => switch (pAdvice.kind) {
    AdviceKind.overspend => (pTexts.adviceTagOverspend, money(pAdvice.first)),
    AdviceKind.decliningMonths => (pTexts.adviceTagDeclining, money(pAdvice.first)),
    AdviceKind.thinMargin => (pTexts.adviceTagThinMargin, '${pAdvice.first} %'),
    AdviceKind.fees => (pTexts.adviceTagFees, money(pAdvice.first)),
    AdviceKind.manyRecurring => (pTexts.adviceTagRecurring, '${pAdvice.first}'),
    AdviceKind.cashHigh => (pTexts.adviceTagCash, '${pAdvice.first} %'),
    AdviceKind.topCategory => (
      StatementsSections.categoryName(pTexts, pAdvice.category ?? StatementCategory.other),
      '${pAdvice.first} %',
    ),
  };

  return [
    const SizedBox(height: 16),
    sectionTitle(pContext, Icons.lightbulb_outline, pTexts.statementsAdviceTitle),
    if (vAdvice.isEmpty)
      Text(pTexts.adviceNone, key: const Key('advice-none'))
    else
      for (final vItem in vAdvice)
        ExpansionTile(
          key: Key('advice-${vItem.kind.name}'),
          tilePadding: EdgeInsets.zero,
          title: Text(tag(vItem).$1),
          trailing: Text(tag(vItem).$2, style: Theme.of(pContext).textTheme.titleSmall),
          childrenPadding: const EdgeInsets.only(bottom: 8),
          expandedAlignment: Alignment.centerLeft,
          children: [Text(text(vItem))],
        ),
    Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(pTexts.adviceDisclaimer, style: Theme.of(pContext).textTheme.bodySmall),
    ),
    if (pSettings case final SettingsController vSettings)
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: OutlinedButton(
          key: const Key('budgets-suggest'),
          onPressed: () async {
            for (final vEntry in suggestBudgets(pLines, pOverrides: pRules).entries) {
              await vSettings.setStatementBudget(vEntry.key, vEntry.value);
            }
            pOnChanged?.call();
          },
          child: Text(pTexts.budgetsSuggest),
        ),
      ),
    const SizedBox(height: 16),
    sectionTitle(pContext, Icons.event_note_outlined, pTexts.quarterlyTitle),
    ExpandableText(pTexts.quarterlyIntro),
    const SizedBox(height: 4),
    for (final vMonth in vQuarter.months)
      LineRow(label: vMonthName.format(vMonth), value: money(vQuarter.incomeByMonth[vMonth] ?? 0)),
    LineRow(
      key: const Key('quarterly-total'),
      label: pTexts.figQuarterTotal,
      value: money(vQuarter.totalCents),
    ),
    if (!vQuarter.complete)
      Text(
        pTexts.figMissing(vQuarter.missing.map(vMonthName.format).join(', ')),
        key: const Key('quarterly-missing'),
      ),
    Padding(padding: const EdgeInsets.only(top: 4), child: ExpandableText(pTexts.quarterlyHint)),
    if (pSettings case final SettingsController vSettings) ...[
      if (!vNoted)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: OutlinedButton(
            key: const Key('declaration-note'),
            onPressed: () async {
              await vSettings.addDeclaration(
                DeclarationRecord(
                  firstMonth: vFirstMonth,
                  totalCents: vQuarter.totalCents,
                  doneOn: pNow,
                ),
              );
              pOnChanged?.call();
            },
            child: Text(pTexts.declarationsNote),
          ),
        ),
      if (vDeclarations.isNotEmpty) ...[
        const SizedBox(height: 8),
        sectionTitle(pContext, Icons.history, pTexts.declarationsHistory),
        for (final vRecord in vDeclarations)
          ListTile(
            key: Key('declaration-${vRecord.firstMonth.toIso8601String()}'),
            contentPadding: EdgeInsets.zero,
            title: Text(vMonthName.format(vRecord.firstMonth)),
            subtitle: Text(vDay.format(vRecord.doneOn)),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(money(vRecord.totalCents), style: Theme.of(pContext).textTheme.titleSmall),
                IconButton(
                  key: Key('declaration-remove-${vRecord.firstMonth.toIso8601String()}'),
                  icon: const Icon(Icons.delete_outline),
                  tooltip: pTexts.declarationRemove,
                  onPressed: () async {
                    await vSettings.removeDeclaration(vRecord.firstMonth);
                    pOnChanged?.call();
                  },
                ),
              ],
            ),
          ),
      ],
    ],
  ];
}
