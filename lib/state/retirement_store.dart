import '../logic/retirement.dart';
import 'settings_controller.dart';

/// Le plan de retraite saisi, rangé dans les réglages du téléphone sous la clé `retirement`.
extension RetirementSettings on SettingsController {
  RetirementPlan? get retirementPlan => RetirementPlan.fromJson(rawSetting('retirement'));

  Future<void> setRetirementPlan(RetirementPlan? pPlan) =>
      setRawSetting('retirement', pPlan?.toJson());
}
