import 'settings_controller.dart';

/// Le nom de la personne qui se sert de l'appli, demandé à la première ouverture : il sert à
/// reconnaître ses papiers parmi ceux des proches. Clé `myName`.
extension MyNameSettings on SettingsController {
  /// Le nom saisi, ou null tant que la question n'a pas été posée.
  String? get myName {
    final vRaw = rawSetting('myName');

    return vRaw is String && vRaw.trim().isNotEmpty ? vRaw.trim() : null;
  }

  Future<void> setMyName(String pName) => setRawSetting('myName', pName.trim());
}
