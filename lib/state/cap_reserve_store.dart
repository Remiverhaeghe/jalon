import 'settings_controller.dart';

/// Réserve de l'épargne dans le cap du mois : quand elle est active, ce qu'il reste à mettre de
/// côté ce mois-ci pour les objectifs est retiré du cap. Coupée au départ.
extension CapReserveSettings on SettingsController {
  bool get capReserveGoals => rawSetting('capReserveGoals') == true;

  Future<void> setCapReserveGoals({required bool pOn}) =>
      setRawSetting('capReserveGoals', pOn ? true : null);
}
