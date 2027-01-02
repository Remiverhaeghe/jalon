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

/// Où en sont les trimestres au départ : bien (tous là), à suivre (huit ou moins en moins) ou en retard.
enum QuartersLight { good, watch, bad }

/// Les trimestres au départ légal si l'on travaille à plein jusque-là (quatre par an), ceux qui
/// manquent et le feu.
({int projected, int missing, QuartersLight light}) quartersOutlook({
  required int have,
  required int need,
  required int yearsLeft,
}) {
  final vProjected = have + 4 * yearsLeft;
  final vMissing = vProjected >= need ? 0 : need - vProjected;

  return (
    projected: vProjected,
    missing: vMissing,
    light: vMissing == 0
        ? QuartersLight.good
        : vMissing <= 8
        ? QuartersLight.watch
        : QuartersLight.bad,
  );
}

/// La décote en points de base : 1,25 % par trimestre manquant, au plus 20 trimestres.
int decoteBp(int pMissingQuarters) => 125 * (pMissingQuarters > 20 ? 20 : pMissingQuarters);

/// La pension à 67 ans, sans décote, d'après celle du départ légal ([pPensionCents]) avec
/// [pMissingQuarters] trimestres manquants.
int pensionAtFullRate(int pPensionCents, int pMissingQuarters) =>
    (pPensionCents * 10000 / (10000 - decoteBp(pMissingQuarters))).round();
