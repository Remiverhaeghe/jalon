/// Les faits qui appuient une demande d'augmentation, tirés des bulletins : ancienneté, temps depuis
/// la dernière hausse, retard du salaire sur la grille de la convention. Rien n'est inventé : un fait
/// qu'on ne peut pas établir est absent.
library;

import 'career.dart';
import 'grid_catchup.dart';

/// Ancienneté en mois à partir de laquelle on la cite, et mois sans hausse à partir desquels on les
/// cite.
const raiseSeniorityMonths = 12;
const raiseLastRaiseMonths = 12;

class RaiseFacts {
  const RaiseFacts({
    this.seniorityYears,
    this.monthsSinceRaise,
    this.gridRisePermille,
    this.salaryRisePermille,
  });

  final int? seniorityYears;
  final int? monthsSinceRaise;

  /// Hausse de la grille et de ton salaire depuis 2025 ; seulement quand ton salaire est resté
  /// derrière.
  final int? gridRisePermille;
  final int? salaryRisePermille;

  bool get hasAny =>
      seniorityYears != null || monthsSinceRaise != null || gridRisePermille != null;
}

RaiseFacts raiseFacts({
  required CareerStatus pStatus,
  required GridCatchUp? pGrid,
  required DateTime pNow,
}) {
  final vSeniority = pStatus.seniorityMonths;
  final vAgo = pStatus.monthsSinceRaise(pNow);

  return RaiseFacts(
    seniorityYears: vSeniority != null && vSeniority >= raiseSeniorityMonths
        ? vSeniority ~/ 12
        : null,
    monthsSinceRaise: vAgo != null && vAgo >= raiseLastRaiseMonths ? vAgo : null,
    gridRisePermille: pGrid != null && pGrid.behind ? pGrid.gridRisePermille : null,
    salaryRisePermille: pGrid != null && pGrid.behind ? pGrid.salaryRisePermille : null,
  );
}
