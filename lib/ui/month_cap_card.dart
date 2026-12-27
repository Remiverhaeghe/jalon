import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/month_cap.dart';
import '../state/settings_controller.dart';
import 'money_overview_screen.dart';

Color _capColor(BuildContext pContext, CapLight pLight) => switch (pLight) {
  CapLight.good => Colors.green.shade400,
  CapLight.watch => Colors.amber.shade600,
  CapLight.bad => Theme.of(pContext).colorScheme.error,
};

/// Carte de l'accueil : le cap du mois, ce qu'on peut encore dépenser par jour, avec un feu.
/// Absente quand le cap ne date pas du mois en cours.
class MonthCapCard extends StatelessWidget {
  const MonthCapCard({super.key, required this.settings, required this.now});

  final SettingsController settings;
  final DateTime now;

  @override
  Widget build(BuildContext pContext) {
    final vCap = currentCap(MonthCap.fromJson(settings.rawSetting(monthCapKey)), now);
    if (vCap == null) {
      return const SizedBox.shrink();
    }
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;

    return Card(
      key: const Key('home-month-cap'),
      child: ListTile(
        leading: Icon(
          Icons.circle,
          key: Key('cap-light-${vCap.light.name}'),
          color: _capColor(pContext, vCap.light),
        ),
        title: Text(
          vTexts.monthCapPerDay(formatMoney(vCap.perDayCents, pLanguage: vLanguage)),
          style: Theme.of(pContext).textTheme.titleMedium,
        ),
        subtitle: Text(vTexts.monthCapDays(vCap.daysLeft)),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(pContext).push(
          MaterialPageRoute<void>(
            builder: (_) => MoneyOverviewScreen(settings: settings, now: now),
          ),
        ),
      ),
    );
  }
}
