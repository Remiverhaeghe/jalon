/// Vue d'ensemble de l'argent : un feu par rubrique et un feu global, celui de la pire rubrique.
library;

import 'month_cap.dart';

enum MoneyLight { good, watch, bad }

/// Les quatre rubriques de l'écran « Ma situation » ; [cap] est null sans prévision du mois.
class MoneyOverview {
  const MoneyOverview({
    required this.cap,
    required this.netCents,
    required this.debtCents,
    required this.goalCents,
    this.heldCents = 0,
  });

  final MonthCap? cap;
  final int netCents;
  final int debtCents;
  final int goalCents;

  /// Argent reçu d'un proche qu'il faudra rendre ; déjà retiré du patrimoine net.
  final int heldCents;

  MoneyLight? get capLight => switch (cap?.light) {
    null => null,
    CapLight.good => MoneyLight.good,
    CapLight.watch => MoneyLight.watch,
    CapLight.bad => MoneyLight.bad,
  };

  /// Rouge sous zéro, orange quand les crédits dépassent la moitié de ce qu'on possède.
  MoneyLight get netLight {
    if (netCents < 0) {
      return MoneyLight.bad;
    }

    return debtCents > 0 && debtCents * 2 > netCents + debtCents
        ? MoneyLight.watch
        : MoneyLight.good;
  }

  /// Orange quand un objectif existe et que le patrimoine net en est à moins du quart.
  MoneyLight get goalLight =>
      goalCents > 0 && netCents * 4 < goalCents ? MoneyLight.watch : MoneyLight.good;

  List<MoneyLight> get lights => [?capLight, netLight, goalLight];

  /// Le pire des feux.
  MoneyLight get overall => lights.contains(MoneyLight.bad)
      ? MoneyLight.bad
      : lights.contains(MoneyLight.watch)
      ? MoneyLight.watch
      : MoneyLight.good;

  /// Combien de rubriques ne sont pas au vert.
  int get pointsToWatch => lights.where((pOne) => pOne != MoneyLight.good).length;
}
