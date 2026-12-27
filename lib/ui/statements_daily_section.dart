import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/daily_spending.dart';
import '../logic/money.dart';
import '../logic/statement.dart';
import '../logic/statement_categories.dart';
import '../logic/statement_recurring.dart';

/// Dépenses de tous les jours : ce qui tombe dans les trente prochains jours, les petites sorties
/// qui se répètent et les trois commerçants où l'on dépense le plus. Chaque bloc est absent
/// quand il n'a rien à dire.
List<Widget> statementsDailySection(
  BuildContext pContext,
  AppLocalizations pTexts, {
  required List<StatementLine> pLines,
  required Map<String, StatementCategory> pRules,
  required DateTime pNow,
}) {
  final vLanguage = Localizations.localeOf(pContext).languageCode;
  String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);
  final vUpcoming = upcomingPayments(detectSubscriptions(pLines, pOverrides: pRules), pNow);
  final vLeaks = smallLeaks(pLines, pOverrides: pRules);
  final vTop = topMerchants(pLines, pOverrides: pRules);
  if (vUpcoming.isEmpty && vLeaks == null && vTop.isEmpty) {
    return const [];
  }
  final vError = Theme.of(pContext).colorScheme.error;

  return [
    const SizedBox(height: 16),
    Card(
      key: const Key('statements-daily'),
      child: Column(
        children: [
          if (vUpcoming.isNotEmpty)
            ListTile(
              key: const Key('daily-upcoming'),
              leading: const Icon(Icons.event_repeat_outlined),
              title: Text(pTexts.dailyUpcoming(vUpcoming.length)),
              trailing: Text(money(paymentsTotalCents(vUpcoming))),
            ),
          if (vLeaks != null)
            ListTile(
              key: const Key('daily-leaks'),
              leading: const Icon(Icons.water_drop_outlined),
              title: Text(pTexts.dailyLeaks(vLeaks.count)),
              trailing: Text(money(vLeaks.totalCents)),
            ),
          for (final vOne in vTop)
            ListTile(
              key: Key('daily-top-${vOne.key}'),
              leading: const Icon(Icons.storefront_outlined),
              title: Text(vOne.label, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: vOne.changePercent == null
                  ? null
                  : Text(
                      vOne.changePercent! > 0
                          ? pTexts.dailyTopUp(vOne.changePercent!)
                          : pTexts.dailyTopDown(-vOne.changePercent!),
                      style: TextStyle(color: vOne.changePercent! > 0 ? vError : null),
                    ),
              trailing: Text(money(vOne.cents)),
            ),
        ],
      ),
    ),
  ];
}
