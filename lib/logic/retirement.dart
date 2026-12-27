/// Retraite : l'écart entre le revenu d'aujourd'hui et la pension estimée, le capital à réunir pour
/// le combler et le versement mensuel qui y mène. Les valeurs sont saisies à la main d'après la
/// simulation de retraite ; ce sont des repères, pas un conseil de placement.
library;

import 'dart:math' as math;

/// Part du revenu qu'on vise à la retraite, en pourcentage.
const retirementTargetPercent = 75;

/// Le capital qui rapporte une rente se calcule au retrait de 4 % par an : 25 fois la rente annuelle.
const retirementCapitalYears = 25;

class RetirementPlan {
  const RetirementPlan({
    required this.incomeCents,
    required this.pensionCents,
    required this.yearsLeft,
    this.savedCents = 0,
    this.rateBp = 200,
    this.targetPercent = retirementTargetPercent,
  });

  /// Revenu net mensuel d'aujourd'hui.
  final int incomeCents;

  /// Pension mensuelle estimée par la simulation.
  final int pensionCents;
  final int yearsLeft;

  /// Épargne déjà mise de côté pour la retraite.
  final int savedCents;

  /// Rendement annuel supposé, en points de base.
  final int rateBp;
  final int targetPercent;

  Map<String, Object?> toJson() => {
    'income': incomeCents,
    'pension': pensionCents,
    'years': yearsLeft,
    'saved': savedCents,
    'rate': rateBp,
    'target': targetPercent,
  };

  static RetirementPlan? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vIncome = pJson['income'];
    final vPension = pJson['pension'];
    final vYears = pJson['years'];
    if (vIncome is! int || vPension is! int || vYears is! int) {
      return null;
    }
    final vSaved = pJson['saved'];
    final vRate = pJson['rate'];
    final vTarget = pJson['target'];

    return RetirementPlan(
      incomeCents: vIncome,
      pensionCents: vPension,
      yearsLeft: vYears,
      savedCents: vSaved is int ? vSaved : 0,
      rateBp: vRate is int ? vRate : 200,
      targetPercent: vTarget is int ? vTarget : retirementTargetPercent,
    );
  }
}

enum ReplacementLight { good, watch, bad }

/// Ce que donne un plan de retraite.
class RetirementOutlook {
  const RetirementOutlook({
    required this.replacementPercent,
    required this.gapCents,
    required this.capitalCents,
    required this.monthlySavingCents,
  });

  /// Pension sur revenu, en pourcentage arrondi.
  final int replacementPercent;

  /// Rente mensuelle qui manque pour atteindre la cible ; 0 quand la pension suffit.
  final int gapCents;

  /// Capital à réunir pour produire cette rente.
  final int capitalCents;

  /// Versement mensuel qui y mène en tenant compte de l'épargne déjà là ; 0 quand elle suffit.
  final int monthlySavingCents;

  bool get covered => gapCents == 0;
}

/// Le feu : vert quand la pension atteint la cible, orange quand elle en couvre au moins la moitié,
/// rouge sinon.
ReplacementLight replacementLight(RetirementOutlook pOutlook, int pTargetPercent) {
  if (pOutlook.covered) {
    return ReplacementLight.good;
  }

  return pOutlook.replacementPercent * 2 >= pTargetPercent
      ? ReplacementLight.watch
      : ReplacementLight.bad;
}

RetirementOutlook retirementOutlook(RetirementPlan pPlan) {
  final vPercent = pPlan.incomeCents <= 0
      ? 0
      : (pPlan.pensionCents * 100 / pPlan.incomeCents).round();
  final vWanted = (pPlan.incomeCents * pPlan.targetPercent / 100).round();
  final vGap = math.max(0, vWanted - pPlan.pensionCents);
  final vCapital = vGap * 12 * retirementCapitalYears;
  final vMonths = pPlan.yearsLeft * 12;
  final vMonthlyRate = math.pow(1 + pPlan.rateBp / 10000, 1 / 12) - 1;
  final vGrownSaved = pPlan.savedCents * math.pow(1 + vMonthlyRate, vMonths);
  final vMissing = vCapital - vGrownSaved;
  var vSaving = 0;
  if (vMissing > 0 && vMonths > 0) {
    vSaving = vMonthlyRate == 0
        ? (vMissing / vMonths).round()
        : (vMissing * vMonthlyRate / (math.pow(1 + vMonthlyRate, vMonths) - 1)).round();
  } else if (vMissing > 0) {
    vSaving = vMissing.round();
  }

  return RetirementOutlook(
    replacementPercent: vPercent,
    gapCents: vGap,
    capitalCents: vCapital,
    monthlySavingCents: vSaving,
  );
}
