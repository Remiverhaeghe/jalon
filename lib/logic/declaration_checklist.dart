/// Liste « avant de déclarer » : les étapes à cocher chaque année, gardées année par année.
library;

enum DeclarationStep {
  rents,
  expenses,
  receipts,
  installment,
  notice;

  static DeclarationStep? fromName(Object? pName) {
    for (final vStep in values) {
      if (vStep.name == pName) {
        return vStep;
      }
    }

    return null;
  }
}

/// Les étapes cochées de [pYear] dans [pJson] (année vers noms d'étapes) ; l'inconnu est ignoré.
Set<DeclarationStep> checkedSteps(Object? pJson, int pYear) {
  if (pJson is! Map<String, Object?>) {
    return {};
  }
  final vNames = pJson['$pYear'];

  return {
    if (vNames is List)
      for (final vName in vNames)
        if (DeclarationStep.fromName(vName) case final DeclarationStep vStep) vStep,
  };
}

/// [pJson] avec l'étape [pStep] cochée ou décochée pour [pYear] ; une année sans étape disparaît.
Map<String, Object?> withStep(
  Object? pJson,
  int pYear,
  DeclarationStep pStep, {
  required bool pChecked,
}) {
  final vAll = pJson is Map<String, Object?> ? {...pJson} : <String, Object?>{};
  final vSteps = checkedSteps(pJson, pYear);
  if (pChecked) {
    vSteps.add(pStep);
  } else {
    vSteps.remove(pStep);
  }
  if (vSteps.isEmpty) {
    vAll.remove('$pYear');
  } else {
    vAll['$pYear'] = [
      for (final vOne in DeclarationStep.values)
        if (vSteps.contains(vOne)) vOne.name,
    ];
  }

  return vAll;
}
