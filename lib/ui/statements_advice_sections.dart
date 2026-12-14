import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/quarterly.dart';
import '../logic/statement.dart';
import '../logic/statement_advice.dart';
import '../logic/statement_categories.dart';
import 'statements_sections.dart';

/// Les pistes d'après les relevés et l'aide à la déclaration trimestrielle de ressources, en bas
/// de l'écran Relevés.
List<Widget> statementsAdviceSections(
  BuildContext pContext,
  AppLocalizations pTexts, {
  required List<StatementLine> pLines,
  required Map<String, StatementCategory> pRules,
  required DateTime pNow,
}) {
  final vLanguage = Localizations.localeOf(pContext).languageCode;
  final vMonthName = DateFormat.yMMMM(vLanguage);
  String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);
  final vTitle = Theme.of(pContext).textTheme.titleMedium;
  final vAdvice = buildAdvice(pLines, pOverrides: pRules);
  final vQuarter = quarterSummary(pLines, pNow, pOverrides: pRules);

  String text(Advice pAdvice) => switch (pAdvice.kind) {
    AdviceKind.overspend => pTexts.adviceOverspend(money(pAdvice.first), money(pAdvice.second)),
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
    const SizedBox(height: 16),
    Text(pTexts.quarterlyTitle, style: vTitle),
    Text(pTexts.quarterlyIntro),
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
    Padding(padding: const EdgeInsets.only(top: 4), child: Text(pTexts.quarterlyHint)),
  ];
}
