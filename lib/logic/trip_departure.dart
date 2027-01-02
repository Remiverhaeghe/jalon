/// Ce qu'il faut sous la main au départ : les numéros utiles selon la zone et les réservations.
library;

import 'trip_plan.dart';
import 'trips.dart';

/// Un numéro utile ; les libellés sont dans les textes de l'appli.
enum UsefulNumber { emergency, samu, police, firefighters }

/// Les numéros à garder pour [pZone] : en France les quatre, en Europe le 112 seul (partout dans
/// l'Union), ailleurs rien d'universel et l'écran renvoie à la liste de France Diplomatie.
List<(UsefulNumber, String)> usefulNumbers(TripZone pZone) => switch (pZone) {
  TripZone.france => const [
    (UsefulNumber.emergency, '112'),
    (UsefulNumber.samu, '15'),
    (UsefulNumber.police, '17'),
    (UsefulNumber.firefighters, '18'),
  ],
  TripZone.europe => const [(UsefulNumber.emergency, '112')],
  TripZone.world => const [],
};

/// Les réservations et dépenses du voyage, ce qui reste à payer d'abord.
List<TripExpense> tripReservations(Trip pTrip) => [
  ...pTrip.expenses.where((pOne) => pOne.planned),
  ...pTrip.expenses.where((pOne) => !pOne.planned),
];
