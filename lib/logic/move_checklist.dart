/// Changement d'adresse : les démarches à faire quand on déménage, dans l'ordre où elles pressent.
/// Seuls les identifiants des démarches cochées sont gardés ; les textes sont dans les ARB.
library;

enum MoveStep {
  mailForward,
  bank,
  homeInsurance,
  energy,
  internet,
  tax,
  employer,
  family,
  healthInsurance,
  carRegistration,
  school,
  subscriptions;

  static MoveStep? fromName(Object? pName) {
    for (final vStep in values) {
      if (vStep.name == pName) {
        return vStep;
      }
    }

    return null;
  }
}

/// Les démarches cochées, relues depuis ce qui est rangé (une valeur inconnue est écartée).
Set<MoveStep> movesDoneFromJson(Object? pJson) => {
  if (pJson is List)
    for (final vName in pJson)
      if (MoveStep.fromName(vName) case final MoveStep vStep) vStep,
};

List<String> movesDoneToJson(Set<MoveStep> pDone) => [
  for (final vStep in MoveStep.values)
    if (pDone.contains(vStep)) vStep.name,
];

/// Coche ou décoche [pStep].
Set<MoveStep> toggleMove(Set<MoveStep> pDone, MoveStep pStep) =>
    pDone.contains(pStep) ? ({...pDone}..remove(pStep)) : {...pDone, pStep};
