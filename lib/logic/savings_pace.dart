/// Rythme réel de l'épargne lu dans les relevés : un objectif qui se remplit tout seul, un feu par
/// mois face à ce qui était prévu, et ce que donne le rythme réel sur douze mois.
library;

import 'cash_flow.dart';
import 'savings.dart';

/// Épargne nette détectée depuis le mois de départ de l'objectif automatique : somme des mois de
/// [pFlow] à partir de [SavingsGoal.autoFrom], jamais négative. 0 pour un objectif manuel.
int autoSavedCents(SavingsGoal pGoal, List<CashFlowMonth> pFlow) {
  final vFrom = pGoal.autoFrom;
  if (vFrom == null) {
    return 0;
  }
  final vStart = DateTime(vFrom.year, vFrom.month);
  var rTotal = 0;
  for (final vMonth in pFlow) {
    if (!vMonth.month.isBefore(vStart)) {
      rTotal += vMonth.savedCents;
    }
  }

  return rTotal < 0 ? 0 : rTotal;
}

/// Ce qui est de côté pour [pGoal] : la somme saisie et l'épargne détectée si l'objectif est
/// automatique.
int effectiveSavedCents(SavingsGoal pGoal, List<CashFlowMonth> pFlow) =>
    pGoal.savedCents + autoSavedCents(pGoal, pFlow);

/// L'objectif vu avec ce qui est de côté, détecté compris, pour les dates et la barre de progrès.
SavingsGoal withDetected(SavingsGoal pGoal, List<CashFlowMonth> pFlow) =>
    pGoal.copyWith(savedCents: effectiveSavedCents(pGoal, pFlow));

enum SavingsLight { good, watch, bad }

/// Feu d'un mois : vert quand l'épargne atteint le prévu, orange à partir de la moitié, rouge en
/// dessous. Sans prévu (0), vert dès qu'on a mis quelque chose de côté, rouge sinon.
SavingsLight savingsLight(int pSavedCents, int pPlannedCents) {
  if (pPlannedCents <= 0) {
    return pSavedCents > 0 ? SavingsLight.good : SavingsLight.bad;
  }
  if (pSavedCents >= pPlannedCents) {
    return SavingsLight.good;
  }

  return pSavedCents * 2 >= pPlannedCents ? SavingsLight.watch : SavingsLight.bad;
}

/// Ce qui sera de côté dans [pMonths] mois au rythme [pPaceCents] par mois, en partant de [pSaved].
int projectedCents(int pSavedCents, int pPaceCents, int pMonths) =>
    pSavedCents + (pPaceCents > 0 ? pPaceCents * pMonths : 0);

/// Mois où [pGoal] est atteint au rythme réel [pPaceCents] ; null sans rythme positif, le mois
/// courant quand c'est déjà fait.
DateTime? reachMonthAtPace(SavingsGoal pGoal, int pPaceCents, DateTime pNow) {
  if (pGoal.reached) {
    return DateTime(pNow.year, pNow.month);
  }
  if (pPaceCents <= 0) {
    return null;
  }

  return DateTime(pNow.year, pNow.month + (pGoal.leftCents / pPaceCents).ceil());
}
