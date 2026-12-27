import 'settings_controller.dart';

/// Verrouillage de l'écran des relevés seul : le code est redemandé à chaque ouverture, même
/// quand l'appli vient d'être déverrouillée. Sans code d'ouverture, il ne fait rien.
extension StatementsLockSettings on SettingsController {
  bool get lockStatements => hasPin && rawSetting('lockStatements') == true;

  Future<void> setLockStatements({required bool pOn}) =>
      setRawSetting('lockStatements', pOn ? true : null);
}
