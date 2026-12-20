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
  final vTitle = Theme.of(pContext).textTheme.titleMedium;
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

  return [
    const SizedBox(height: 16),
    Text(pTexts.statementsAdviceTitle, style: vTitle),
    if (vAdvice.isEmpty)
      Text(pTexts.adviceNone, key: const Key('advice-none'))
    else
      for (final vItem in vAdvice)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(text(vItem), key: Key('advice-${vItem.kind.name}')),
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
    Text(pTexts.quarterlyTitle, style: vTitle),
    ExpandableText(pTexts.quarterlyIntro),
    const SizedBox(height: 4),
    for (final vMonth in vQuarter.months)
      Text(
        pTexts.quarterlyMonthRow(
          vMonthName.format(vMonth),
          money(vQuarter.incomeByMonth[vMonth] ?? 0),
        ),
      ),
    Text(
      pTexts.quarterlyTotal(money(vQuarter.totalCents)),
      key: const Key('quarterly-total'),
      style: const TextStyle(fontWeight: FontWeight.w600),
    ),
    if (!vQuarter.complete)
      Text(
        pTexts.quarterlyMissing(vQuarter.missing.map(vMonthName.format).join(', ')),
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
        Text(pTexts.declarationsHistory, style: vTitle),
        for (final vRecord in vDeclarations)
          ListTile(
            key: Key('declaration-${vRecord.firstMonth.toIso8601String()}'),
            contentPadding: EdgeInsets.zero,
            title: Text(
              pTexts.declarationRow(
                vMonthName.format(vRecord.firstMonth),
                money(vRecord.totalCents),
                vDay.format(vRecord.doneOn),
              ),
            ),
            trailing: IconButton(
              key: Key('declaration-remove-${vRecord.firstMonth.toIso8601String()}'),
              icon: const Icon(Icons.delete_outline),
              tooltip: pTexts.declarationRemove,
              onPressed: () async {
                await vSettings.removeDeclaration(vRecord.firstMonth);
                pOnChanged?.call();
              },
            ),
          ),
      ],
    ],
  ];
}
