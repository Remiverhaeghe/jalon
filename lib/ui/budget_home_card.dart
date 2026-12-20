import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/year_budget.dart';
import '../state/items_controller.dart';
import '../state/settings_controller.dart';
import 'year_budget_screen.dart';

/// Carte de l'accueil : ce qu'il faut mettre de côté ce mois pour couvrir les grosses dépenses qui
/// restent d'ici la fin de l'année, avec un accès direct au budget de l'année. Absente quand rien
/// de gros n'est à venir.
class BudgetHomeCard extends StatelessWidget {
  const BudgetHomeCard({super.key, required this.items, this.settings});

  final ItemsController items;
  final SettingsController? settings;

  @override
  Widget build(BuildContext pContext) {
    final vYear = items.now.year;
    final vExpenses = bigExpensesOfYear(
      items.items,
      vYear,
      pRental: settings?.rental,
      pInstallmentCents: settings?.taxInstallmentCents ?? 0,
    );
    final vProvision = provisionFor(vExpenses, vYear, items.now);
    if (vProvision.remainingCents <= 0 || vProvision.monthsLeft == 0) {
      return const SizedBox.shrink();
    }
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;

    return Card(
      child: ListTile(
        key: const Key('home-budget-card'),
        leading: const Icon(Icons.savings_outlined),
        title: Text(vTexts.homeBudgetTitle),
        subtitle: Text(
          vTexts.homeBudgetBody(
            formatMoney(vProvision.remainingMonthlyCents, pLanguage: vLanguage),
            formatMoney(vProvision.remainingCents, pLanguage: vLanguage),
          ),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(pContext).push(
          MaterialPageRoute<void>(
            builder: (_) => YearBudgetScreen(items: items, settings: settings),
          ),
        ),
      ),
    );
  }
}
