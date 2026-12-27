import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/statement_watch.dart';
import '../state/settings_controller.dart';
import 'category_icon.dart';
import 'statements_sections.dart';

/// Carte de l'accueil : familles dont le plafond du dernier mois lu est atteint ou dépassé. Absente
/// sans alerte.
class BudgetAlertCard extends StatelessWidget {
  const BudgetAlertCard({super.key, required this.settings});

  final SettingsController settings;

  @override
  Widget build(BuildContext pContext) {
    final vAlerts = settings.budgetAlerts;
    final vMonth = vAlerts.month;
    if (vMonth == null || vAlerts.isEmpty) {
      return const SizedBox.shrink();
    }
    final vTexts = AppLocalizations.of(pContext);
    final vLocale = Localizations.localeOf(pContext);
    String money(int pCents) => formatMoney(pCents, pLanguage: vLocale.languageCode);

    return Card(
      key: const Key('home-budget-alert'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              vAlerts.alerts.isEmpty
                  ? vTexts.watchTitle
                  : vTexts.budgetAlertTitle(DateFormat.yMMMM(vLocale.toString()).format(vMonth)),
              style: Theme.of(pContext).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            for (final vOne in vAlerts.watch)
              Text(_watchText(vTexts, vOne, money), key: Key('watch-${vOne.kind.name}')),
            for (final vAlert in vAlerts.alerts)
              Row(
                key: Key('budget-alert-${vAlert.category.name}'),
                children: [
                  Icon(categoryIcon(vAlert.category), size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      vAlert.over
                          ? vTexts.budgetAlertOver(
                              StatementsSections.categoryName(vTexts, vAlert.category),
                              money(vAlert.spentCents),
                              money(vAlert.limitCents),
                            )
                          : vTexts.budgetAlertNear(
                              StatementsSections.categoryName(vTexts, vAlert.category),
                              money(vAlert.spentCents),
                              money(vAlert.limitCents),
                            ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

String _watchText(AppLocalizations pTexts, WatchAlert pAlert, String Function(int) pMoney) =>
    switch (pAlert.kind) {
      WatchKind.unusual => pTexts.watchUnusual(pAlert.label, pMoney(pAlert.cents)),
      WatchKind.doubled => pTexts.watchDoubled(pAlert.label, pMoney(pAlert.cents)),
      WatchKind.priceUp => pTexts.watchPriceUp(pAlert.label, pMoney(pAlert.cents)),
      WatchKind.overdraft => pTexts.watchOverdraft(pMoney(pAlert.cents)),
    };
