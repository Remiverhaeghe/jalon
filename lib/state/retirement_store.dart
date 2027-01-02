import '../logic/retirement.dart';
import 'settings_controller.dart';

/// Le plan de retraite saisi, rangé dans les réglages du téléphone sous la clé `retirement`.
extension RetirementSettings on SettingsController {
  RetirementPlan? get retirementPlan => RetirementPlan.fromJson(rawSetting('retirement'));

  Future<void> setRetirementPlan(RetirementPlan? pPlan) =>
      setRawSetting('retirement', pPlan?.toJson());
}

/// Les démarches de retraite déjà faites, cochées dans l'écran « Retraite » (clé `retirementSteps`).
extension RetirementStepsSettings on SettingsController {
  Set<String> get retirementSteps {
    final vRaw = rawSetting('retirementSteps');

    return vRaw is List ? {for (final vStep in vRaw) vStep.toString()} : <String>{};
  }

  Future<void> setRetirementStep(String pStep, {required bool pDone}) {
    final vSteps = retirementSteps;
    pDone ? vSteps.add(pStep) : vSteps.remove(pStep);

    return setRawSetting('retirementSteps', vSteps.toList()..sort());
  }
}

/// Les trimestres validés lus sur le relevé de carrière (clé `retirementQuarters`).
extension RetirementQuartersSettings on SettingsController {
  int? get retirementQuarters {
    final vRaw = rawSetting('retirementQuarters');

    return vRaw is int && vRaw > 0 ? vRaw : null;
  }

  Future<void> setRetirementQuarters(int? pQuarters) =>
      setRawSetting('retirementQuarters', pQuarters);
}
