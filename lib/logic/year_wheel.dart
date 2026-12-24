import 'year_budget.dart';

/// Ce que la roue de l'année montre : la part déjà payée et le reste à venir des grosses dépenses.
class YearWheel {
  const YearWheel({required this.paidCents, required this.comingCents});

  final int paidCents;
  final int comingCents;

  int get totalCents => paidCents + comingCents;

  /// Part déjà payée, de 0 à 1 ; 0 quand il n'y a aucune dépense.
  double get paidFraction => totalCents <= 0 ? 0 : paidCents / totalCents;

  /// Rien à montrer quand aucune grosse dépense n'est prévue.
  bool get isEmpty => totalCents <= 0;
}

/// Roue de l'année [pYear] d'après [pExpenses] à la date [pNow] : payé jusqu'à aujourd'hui,
/// à venir ensuite.
YearWheel yearWheelOf(List<BigExpense> pExpenses, int pYear, DateTime pNow) {
  final vProvision = provisionFor(pExpenses, pYear, pNow);

  return YearWheel(
    paidCents: vProvision.totalCents - vProvision.remainingCents,
    comingCents: vProvision.remainingCents,
  );
}
