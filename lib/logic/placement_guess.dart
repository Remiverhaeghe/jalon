import 'statement_money.dart';

/// Ce que « Où placer mon argent » peut remplir seul : le solde du compte courant, les dépenses
/// et le versement possible par mois. Une valeur non trouvée reste null.
class PlacementGuess {
  const PlacementGuess({this.balanceCents, this.spentCents, this.monthlyCents});

  final int? balanceCents;
  final int? spentCents;
  final int? monthlyCents;

  bool get isEmpty => balanceCents == null && spentCents == null && monthlyCents == null;
}

/// Nombre de mois récents lus pour la moyenne.
const placementGuessMonths = 3;

/// Arrondi du versement proposé : on ne propose jamais plus que ce qui reste vraiment.
const placementMonthlyStepCents = 1000;

/// Déduit les trois champs. Solde : les comptes suivis disponibles moins ce qui est déjà placé
/// ([pHeldCents]). Dépenses : moyenne des derniers mois des relevés. Versement : la moitié de ce
/// qui reste en moyenne, arrondie à 10 € vers le bas.
PlacementGuess guessPlacement({
  required int? pAvailableCents,
  required int pHeldCents,
  required List<MonthRow> pMonths,
}) {
  final vBalance = pAvailableCents == null ? null : pAvailableCents - pHeldCents;
  final vUsed = [
    for (final vRow in pMonths)
      if (vRow.spentCents > 0) vRow,
  ];
  final vRecent = vUsed.length > placementGuessMonths
      ? vUsed.sublist(vUsed.length - placementGuessMonths)
      : vUsed;
  if (vRecent.isEmpty) {
    return PlacementGuess(balanceCents: vBalance != null && vBalance > 0 ? vBalance : null);
  }
  final vSpent = vRecent.fold(0, (pSum, pRow) => pSum + pRow.spentCents) ~/ vRecent.length;
  final vLeft = vRecent.fold(0, (pSum, pRow) => pSum + pRow.leftCents) ~/ vRecent.length;
  final vHalf = vLeft > 0 ? vLeft ~/ 2 : 0;
  final vMonthly = (vHalf ~/ placementMonthlyStepCents) * placementMonthlyStepCents;

  return PlacementGuess(
    balanceCents: vBalance != null && vBalance > 0 ? vBalance : null,
    spentCents: vSpent > 0 ? vSpent : null,
    monthlyCents: vMonthly > 0 ? vMonthly : null,
  );
}
