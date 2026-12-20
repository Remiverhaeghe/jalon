/// Déficit foncier reportable cumulé : chaque année au réel peut laisser un déficit (intérêts non
/// couverts, charges au-delà du plafond) qui s'impute sur les bénéfices fonciers des dix années
/// suivantes, le plus ancien d'abord. Une aide au calcul, pas un conseil fiscal.
library;

import 'rental.dart';
import 'rental_tax.dart';

/// Nombre d'années pendant lesquelles un déficit reste reportable.
const deficitCarryYears = 10;

/// Un déficit né en [year] : [leftCents] reste à imputer, jusqu'en [lastYear] inclus.
class CarriedDeficit {
  const CarriedDeficit({required this.year, required this.leftCents});

  final int year;
  final int leftCents;

  int get lastYear => year + deficitCarryYears;
}

/// Déficits encore reportables à la fin de [pYear] : on rejoue les [deficitCarryYears] années
/// précédentes, chaque bénéfice foncier consommant d'abord les déficits les plus anciens encore
/// valables. Les déficits épuisés ou périmés n'y figurent pas.
List<CarriedDeficit> carriedDeficits(RentalData pData, int pYear) {
  final rStock = <CarriedDeficit>[];
  for (var vYear = pYear - deficitCarryYears; vYear <= pYear; vYear++) {
    final vReturn = foncierReturn(pData, vYear);
    var vProfit = vReturn.realTaxable;
    final vNext = <CarriedDeficit>[];
    for (final vDeficit in rStock) {
      if (vDeficit.lastYear < vYear) {
        continue;
      }
      final vUsed = vProfit < vDeficit.leftCents ? vProfit : vDeficit.leftCents;
      vProfit -= vUsed;
      final vLeft = vDeficit.leftCents - vUsed;
      if (vLeft > 0) {
        vNext.add(CarriedDeficit(year: vDeficit.year, leftCents: vLeft));
      }
    }
    if (vReturn.carriedDeficit > 0) {
      vNext.add(CarriedDeficit(year: vYear, leftCents: vReturn.carriedDeficit));
    }
    rStock
      ..clear()
      ..addAll(vNext);
  }

  return rStock;
}

/// Total des déficits encore reportables à la fin de [pYear].
int carriedDeficitTotal(RentalData pData, int pYear) =>
    carriedDeficits(pData, pYear).fold(0, (pSum, pDeficit) => pSum + pDeficit.leftCents);
