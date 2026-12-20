import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/rental_yield.dart';
import '../state/items_controller.dart';
import '../state/settings_controller.dart';
import 'rental_screen.dart';

/// Carte de l'accueil pour les bailleurs : loyers de l'année, mois sans bail et rendement net
/// quand le prix de revient est saisi, avec un accès direct aux logements. Absente sans logement.
class RentalHomeCard extends StatelessWidget {
  const RentalHomeCard({super.key, required this.items, required this.settings});

  final ItemsController items;
  final SettingsController settings;

  @override
  Widget build(BuildContext pContext) {
    final vData = settings.rental;
    if (vData.units.isEmpty) {
      return const SizedBox.shrink();
    }
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vYear = items.now.year;
    var vRents = 0;
    var vVacant = 0;
    var vCosts = 0;
    var vPrice = 0;
    for (final vUnit in vData.units) {
      final vYield = unitYield(vData, vUnit, vYear);
      vRents += vYield.rents;
      vVacant += vYield.vacantMonths ?? 0;
      vCosts += vYield.costs;
      vPrice += vUnit.priceCents;
    }
    final vNet = vPrice <= 0 ? null : (vRents - vCosts) / vPrice;
    final vLines = [
      vTexts.homeRentalBody(vYear, formatMoney(vRents, pLanguage: vLanguage)),
      if (vVacant > 0) vTexts.homeRentalVacant(vVacant),
      if (vNet != null) vTexts.homeRentalNet((vNet * 100).toStringAsFixed(1).replaceAll('.', ',')),
    ];

    return Card(
      child: ListTile(
        key: const Key('home-rental-card'),
        leading: const Icon(Icons.apartment_outlined),
        title: Text(vTexts.homeRentalTitle),
        subtitle: Text(vLines.join(' · ')),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(pContext).push(
          MaterialPageRoute<void>(
            builder: (_) => RentalScreen(settings: settings, now: items.now, items: items),
          ),
        ),
      ),
    );
  }
}
