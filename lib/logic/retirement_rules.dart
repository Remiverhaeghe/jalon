/// Ce que la réglementation demande à une génération : l'âge légal de départ et les trimestres pour
/// le taux plein.
class RetirementRule {
  const RetirementRule({required this.ageMonths, required this.quarters});

  /// L'âge légal, en mois.
  final int ageMonths;

  /// Les trimestres requis pour le taux plein.
  final int quarters;

  int get ageYears => ageMonths ~/ 12;
  int get ageRestMonths => ageMonths % 12;
}

/// L'âge de départ à partir duquel on a le taux plein quel que soit le nombre de trimestres.
const retirementFullRateAge = 67;

/// La règle de la génération née le [pBirth], avec la suspension de la réforme de 2023 (départs à
/// partir du 1er septembre 2026, jusqu'en janvier 2028) : 62 ans et 9 mois jusqu'à mars 1965, puis
/// 3 mois de plus par génération jusqu'à 64 ans. Nulle avant 1963, dont la règle n'est pas tenue ici.
/// À revoir chaque année.
RetirementRule? retirementRuleFor(DateTime pBirth) {
  final vYear = pBirth.year;
  if (vYear < 1963) {
    return null;
  }
  if (vYear <= 1964 || (vYear == 1965 && pBirth.month <= 3)) {
    return const RetirementRule(ageMonths: 753, quarters: 170);
  }

  return switch (vYear) {
    1965 => const RetirementRule(ageMonths: 756, quarters: 171),
    1966 => const RetirementRule(ageMonths: 759, quarters: 172),
    1967 => const RetirementRule(ageMonths: 762, quarters: 172),
    1968 => const RetirementRule(ageMonths: 765, quarters: 172),
    _ => const RetirementRule(ageMonths: 768, quarters: 172),
  };
}

/// Le premier jour où l'on peut partir : la date de naissance plus l'âge légal.
DateTime legalDepartureDate(DateTime pBirth, RetirementRule pRule) =>
    DateTime(pBirth.year, pBirth.month + pRule.ageMonths, pBirth.day);

/// Le jour à partir duquel demander sa retraite : six mois avant le départ.
DateTime retirementRequestFrom(DateTime pDeparture) =>
    DateTime(pDeparture.year, pDeparture.month - 6, pDeparture.day);
