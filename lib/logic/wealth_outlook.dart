/// Le regard vers l'avant sur l'argent : ce qu'il devient en dix ans, de combien de mois de dépenses
/// on dispose, les plafonds presque atteints et les dates clés d'un PEA ou d'une assurance vie.
library;

import 'net_worth.dart';
import 'placement.dart';

/// Valeur au bout de [pYears] ans de [pStartCents] placés à [pRateBp] (points de base par an), avec
/// [pMonthlyCents] versés chaque mois ; les intérêts se composent chaque mois.
int projectedCents({
  required int pStartCents,
  required int pMonthlyCents,
  required int pRateBp,
  required int pYears,
}) {
  final vRate = pRateBp / 10000 / 12;
  var rValue = pStartCents.toDouble();
  for (var vMonth = 0; vMonth < pYears * 12; vMonth++) {
    rValue = rValue * (1 + vRate) + pMonthlyCents;
  }

  return rValue.round();
}

/// Dix ans plus tard : avec le plan, et en laissant tout sur le compte sans intérêts.
typedef Projection = ({int years, int withPlanCents, int onAccountCents});

/// La projection de [pPlan] sur [pYears] ans : chaque ligne au taux de son placement, ce qui est
/// gardé ou sans place à 0 %, et le versement mensuel [pMonthlyCents] dans le placement le mieux
/// rémunéré du plan.
Projection projection({
  required PlacementPlan pPlan,
  required int pMonthlyCents,
  List<RateOption> pRates = defaultRates,
  int pYears = 10,
}) {
  int rateOf(SavingsProduct pProduct) =>
      pRates.firstWhere((pRate) => pRate.product == pProduct).rateBp;
  var vTotal = pPlan.keepCents + pPlan.leftCents;
  for (final vLine in pPlan.lines) {
    vTotal += projectedCents(
      pStartCents: vLine.putCents,
      pMonthlyCents: 0,
      pRateBp: rateOf(vLine.product),
      pYears: pYears,
    );
  }
  final vBest = pPlan.lines.isEmpty ? 0 : rateOf(pPlan.lines.first.product);
  vTotal += projectedCents(
    pStartCents: 0,
    pMonthlyCents: pMonthlyCents,
    pRateBp: vBest,
    pYears: pYears,
  );

  return (
    years: pYears,
    withPlanCents: vTotal,
    onAccountCents: pPlan.balanceCents + pMonthlyCents * 12 * pYears,
  );
}

enum PrecautionLevel { good, watch, bad }

/// Mois de dépenses de précaution en dessous desquels on est exposé.
const precautionBadMonths = 3;

/// Mois de dépenses qu'il faut avoir de côté pour être serein.
const precautionGoodMonths = 6;

/// Combien de mois de dépenses [pAvailableCents] couvre, et le feu qui va avec ; null sans dépenses
/// connues.
({int months, PrecautionLevel level})? precaution(int pAvailableCents, int pMonthlySpentCents) {
  if (pMonthlySpentCents <= 0) {
    return null;
  }
  final vMonths = pAvailableCents <= 0 ? 0 : pAvailableCents ~/ pMonthlySpentCents;

  return (
    months: vMonths,
    level: vMonths < precautionBadMonths
        ? PrecautionLevel.bad
        : vMonths < precautionGoodMonths
        ? PrecautionLevel.watch
        : PrecautionLevel.good,
  );
}

enum CeilingState { almost, full }

/// Part du plafond à partir de laquelle un placement est « presque plein », en pour cent.
const ceilingAlmostPercent = 90;

typedef CeilingAlert = ({SavingsProduct product, CeilingState state});

/// Les placements à plafond de [pRates] que [pHeld] remplit presque ou tout à fait.
List<CeilingAlert> ceilingAlerts(Map<SavingsProduct, int> pHeld, List<RateOption> pRates) => [
  for (final vRate in pRates)
    if (vRate.ceilingCents != null && (pHeld[vRate.product] ?? 0) > 0)
      if ((pHeld[vRate.product]! >= vRate.ceilingCents!))
        (product: vRate.product, state: CeilingState.full)
      else if (pHeld[vRate.product]! * 100 >= vRate.ceilingCents! * ceilingAlmostPercent)
        (product: vRate.product, state: CeilingState.almost),
];

enum MilestoneKind { lifeInsuranceEightYears, peaFiveYears }

typedef Milestone = ({Holding holding, MilestoneKind kind, DateTime date, bool reached});

/// Dates clés : les huit ans d'une assurance vie et les cinq ans d'un PEA, quand le jour d'ouverture
/// est connu. Seules comptent les dates à venir dans [pAheadDays] jours ou passées depuis moins d'un
/// an.
List<Milestone> holdingMilestones(List<Holding> pHoldings, DateTime pNow, {int pAheadDays = 180}) {
  final vToday = DateTime(pNow.year, pNow.month, pNow.day);
  final vFrom = DateTime(vToday.year - 1, vToday.month, vToday.day);
  final vTo = vToday.add(Duration(days: pAheadDays));
  final vResult = <Milestone>[];
  for (final vOne in pHoldings) {
    final vOpened = vOne.openedOn;
    if (vOpened == null) {
      continue;
    }
    final MilestoneKind? vKind = placeOf(vOne) == HoldingPlace.lifeInsurance
        ? MilestoneKind.lifeInsuranceEightYears
        : RegExp(r'\bpea\b').hasMatch(vOne.name.toLowerCase())
        ? MilestoneKind.peaFiveYears
        : null;
    if (vKind == null) {
      continue;
    }
    final vYears = vKind == MilestoneKind.lifeInsuranceEightYears ? 8 : 5;
    final vDate = DateTime(vOpened.year + vYears, vOpened.month, vOpened.day);
    if (!vDate.isBefore(vFrom) && !vDate.isAfter(vTo)) {
      vResult.add((holding: vOne, kind: vKind, date: vDate, reached: !vDate.isAfter(vToday)));
    }
  }

  return vResult..sort((pA, pB) => pA.date.compareTo(pB.date));
}
