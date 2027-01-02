/// L'épargne salariale et la bourse en un coup d'œil : le total de ce qui est placé en PEE, PER,
/// PERCO, PEA ou compte-titres, et un feu par produit selon l'âge de sa dernière valeur. Une valeur
/// de bourse bouge tous les jours : au-delà de trois mois sans mise à jour le feu passe à l'orange,
/// au-delà de six mois au rouge.
library;

import 'money_overview.dart';
import 'net_worth.dart';

/// Un produit d'épargne salariale ou de bourse et l'âge de sa dernière valeur.
class MarketProduct {
  const MarketProduct({required this.holding, required this.place, required this.daysOld});

  final Holding holding;
  final HoldingPlace place;

  /// Jours depuis la dernière mise à jour ; null quand la valeur n'a jamais été datée.
  final int? daysOld;

  /// Vert jusqu'à 92 jours, orange jusqu'à 183 jours ou sans date, rouge au-delà.
  MoneyLight get light {
    final vDays = daysOld;
    if (vDays == null) {
      return MoneyLight.watch;
    }
    if (vDays <= 92) {
      return MoneyLight.good;
    }

    return vDays <= 183 ? MoneyLight.watch : MoneyLight.bad;
  }
}

class MarketSavings {
  const MarketSavings({required this.products});

  final List<MarketProduct> products;

  bool get isEmpty => products.isEmpty;

  int _sum(HoldingPlace pPlace) => products
      .where((pOne) => pOne.place == pPlace)
      .fold(0, (pSum, pOne) => pSum + pOne.holding.cents);

  int get employeeCents => _sum(HoldingPlace.employeeSavings);
  int get stocksCents => _sum(HoldingPlace.stocks);
  int get totalCents => employeeCents + stocksCents;

  /// Le pire feu des produits ; vert sans produit.
  MoneyLight get light {
    final vLights = products.map((pOne) => pOne.light).toSet();
    if (vLights.contains(MoneyLight.bad)) {
      return MoneyLight.bad;
    }

    return vLights.contains(MoneyLight.watch) ? MoneyLight.watch : MoneyLight.good;
  }
}

/// Les produits de bourse et d'épargne salariale de [pHoldings] au jour [pNow], le plus en retard
/// d'abord ; la banque et l'assurance vie n'en font pas partie.
MarketSavings marketSavings(List<Holding> pHoldings, DateTime pNow) {
  final vToday = DateTime(pNow.year, pNow.month, pNow.day);
  final vProducts = <MarketProduct>[];
  for (final vHolding in pHoldings) {
    final vPlace = placeOf(vHolding);
    if (vPlace != HoldingPlace.stocks && vPlace != HoldingPlace.employeeSavings) {
      continue;
    }
    final vOn = vHolding.updatedOn;
    vProducts.add(
      MarketProduct(
        holding: vHolding,
        place: vPlace,
        daysOld: vOn == null
            ? null
            : vToday.difference(DateTime(vOn.year, vOn.month, vOn.day)).inDays,
      ),
    );
  }
  vProducts.sort((pA, pB) {
    final vByLight = pB.light.index.compareTo(pA.light.index);

    return vByLight != 0 ? vByLight : pB.holding.cents.compareTo(pA.holding.cents);
  });

  return MarketSavings(products: vProducts);
}
