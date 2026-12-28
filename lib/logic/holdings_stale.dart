/// Les valeurs à remettre à jour : un compte ou un placement dont la valeur n'a pas été revue depuis
/// longtemps (ou jamais datée) ne dit plus où est l'argent.
library;

import 'net_worth.dart';

/// Jours après lesquels une valeur est à revoir : un trimestre.
const holdingStaleDays = 90;

/// Les comptes de [pHoldings] dont la valeur date de plus de [holdingStaleDays] jours à [pNow], ou
/// n'a pas de date.
List<Holding> staleHoldings(List<Holding> pHoldings, DateTime pNow) {
  final vLimit = DateTime(pNow.year, pNow.month, pNow.day - holdingStaleDays);

  return [
    for (final vOne in pHoldings)
      if (vOne.updatedOn == null || vOne.updatedOn!.isBefore(vLimit)) vOne,
  ];
}
