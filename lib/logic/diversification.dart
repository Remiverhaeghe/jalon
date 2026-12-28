/// Répartition de l'argent entre les lieux (banque, assurance vie, bourse, épargne salariale) et
/// verdict simple : trop de l'argent au même endroit, ce sont tous les œufs dans le même panier.
library;

import 'net_worth.dart';

/// Part de l'argent au même endroit au-delà de laquelle il faut regarder.
const diversifyWatchPercent = 50;

/// Part au-delà de laquelle l'argent est trop concentré.
const diversifyBadPercent = 75;

enum DiversityLight { good, watch, bad }

/// La part d'un lieu, en pour cent entier.
typedef PlaceShare = ({HoldingPlace place, int cents, int percent});

/// La répartition : les parts (du plus gros au plus petit), la plus grosse part et le feu.
class Diversification {
  const Diversification({required this.shares, required this.light});

  final List<PlaceShare> shares;
  final DiversityLight light;

  PlaceShare get biggest => shares.first;
}

/// Répartition de [pHoldings] entre les lieux ; null quand rien de positif n'est suivi. Seul le
/// positif compte : un solde négatif n'est pas un placement.
Diversification? diversification(List<Holding> pHoldings) {
  final vTotals = [
    for (final vOne in placeTotals([
      for (final vHolding in pHoldings)
        if (vHolding.cents > 0) vHolding,
    ]))
      vOne,
  ];
  final vSum = vTotals.fold(0, (pSum, pOne) => pSum + pOne.cents);
  if (vSum <= 0) {
    return null;
  }
  final vShares = [
    for (final vOne in vTotals)
      (place: vOne.place, cents: vOne.cents, percent: (vOne.cents * 100 / vSum).round()),
  ]..sort((pA, pB) => pB.cents.compareTo(pA.cents));
  final vTop = vShares.first.cents * 100 / vSum;

  return Diversification(
    shares: vShares,
    light: vTop > diversifyBadPercent
        ? DiversityLight.bad
        : vTop > diversifyWatchPercent
        ? DiversityLight.watch
        : DiversityLight.good,
  );
}
