/// Ce que le temps partiel change pour la retraite, sans rien promettre : les trimestres se valident
/// au salaire cotisé (150 fois le SMIC horaire par trimestre), pas aux heures, alors qu'à
/// l'Agirc-Arrco les points suivent le salaire brut, donc le taux d'activité. Le seuil vient de la
/// circulaire de la Cnav ; une année sans seuil connu n'est pas évaluée.
library;

/// Salaire cotisé qui valide un trimestre, par année, en centimes (150 × SMIC horaire brut).
/// 2026 : 150 × 12,02 € = 1 803 € (circulaire Cnav 2025-33 du 23 décembre 2025).
const quarterThresholdCents = <int, int>{2026: 180300};

class PensionView {
  const PensionView({
    required this.quarters,
    required this.thresholdCents,
    required this.pointsPercent,
  });

  /// Trimestres validés dans l'année au rythme du dernier bulletin, de 0 à 4.
  final int quarters;
  final int thresholdCents;

  /// Part des points de retraite complémentaire d'un temps plein, en pour cent.
  final int pointsPercent;

  bool get full => quarters >= 4;
}

/// Le point retraite de l'année [pYear] à partir du brut mensuel [pMonthlyGrossCents] du dernier
/// bulletin (douze mois supposés) et du taux d'activité ; null sans seuil connu pour l'année ou sans
/// brut.
PensionView? pensionView({
  required int pYear,
  required int? pMonthlyGrossCents,
  required int pActivityPercent,
}) {
  final vThreshold = quarterThresholdCents[pYear];
  if (vThreshold == null || pMonthlyGrossCents == null || pMonthlyGrossCents <= 0) {
    return null;
  }
  final vQuarters = (pMonthlyGrossCents * 12 ~/ vThreshold).clamp(0, 4);

  return PensionView(
    quarters: vQuarters,
    thresholdCents: vThreshold,
    pointsPercent: pActivityPercent.clamp(10, 100),
  );
}
