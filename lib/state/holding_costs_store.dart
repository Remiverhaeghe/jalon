import '../logic/real_worth.dart';
import 'settings_controller.dart';

/// Ce que Rémi sait des frais de chaque placement, rangé dans les réglages du téléphone sous la
/// clé `holdingCosts`.
extension HoldingCostsSettings on SettingsController {
  List<HoldingCosts> get holdingCosts => costsFromJson(rawSetting('holdingCosts'));

  Future<void> setHoldingCosts(HoldingCosts pCosts) async {
    final vAll = holdingCosts.where((pOne) => pOne.holdingId != pCosts.holdingId).toList()
      ..add(pCosts);
    await setRawSetting('holdingCosts', costsToJson(vAll));
  }
}
