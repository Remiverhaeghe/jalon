import '../logic/job_overview.dart';
import 'settings_controller.dart';

/// Le taux d'activité de chaque personne (80 pour un 80 %), saisi à la main, sous la clé
/// `jobActivity` (profil → pour cent). Sans valeur, c'est un temps plein.
extension JobActivitySettings on SettingsController {
  int activityOf(String pOwnerId) {
    final vRaw = rawSetting('jobActivity');
    final vOne = vRaw is Map<String, Object?> ? vRaw[pOwnerId] : null;

    return vOne is int && validActivityPercent(vOne) ? vOne : 100;
  }

  Future<void> setActivity(String pOwnerId, int pPercent) async {
    if (!validActivityPercent(pPercent)) {
      return;
    }
    final vRaw = rawSetting('jobActivity');
    final vAll = <String, Object?>{if (vRaw is Map<String, Object?>) ...vRaw};
    vAll[pOwnerId] = pPercent;
    await setRawSetting('jobActivity', vAll);
  }
}
