import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../state/settings_controller.dart';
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
    if (vMonth == null || vAlerts.alerts.isEmpty) {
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
              vTexts.budgetAlertTitle(DateFormat.yMMMM(vLocale.toString()).format(vMonth)),
              style: Theme.of(pContext).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            for (final vAlert in vAlerts.alerts)
              Text(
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
                key: Key('budget-alert-${vAlert.category.name}'),
              ),
          ],
        ),
      ),
    );
  }
}
