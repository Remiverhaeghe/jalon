import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/deficit_carry.dart';
import '../logic/rental.dart';

/// Déficits fonciers encore reportables à la fin de l'année : un par année d'origine, avec la
/// dernière année où il s'impute. Absente quand il n'y en a pas.
class RentalDeficitCard extends StatelessWidget {
  const RentalDeficitCard({super.key, required this.data, required this.year, required this.money});

  final RentalData data;
  final int year;
  final String Function(int) money;

  @override
  Widget build(BuildContext pContext) {
    final vFound = carriedDeficits(data, year);
    if (vFound.isEmpty) {
      return const SizedBox.shrink();
    }
    final vTexts = AppLocalizations.of(pContext);
    final vTotal = vFound.fold(0, (pSum, pDeficit) => pSum + pDeficit.leftCents);

    return Card(
      key: const Key('rental-deficit-card'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              vTexts.rentalDeficitTitle(money(vTotal)),
              style: Theme.of(pContext).textTheme.titleMedium,
            ),
            for (final vDeficit in vFound)
              Text(
                vTexts.rentalDeficitLine(
                  vDeficit.year,
                  money(vDeficit.leftCents),
                  vDeficit.lastYear,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
