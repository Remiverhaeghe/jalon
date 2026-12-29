import '../logic/setup_guide.dart';
import 'settings_controller.dart';

/// Les étapes du guide de démarrage laissées de côté, par personne, sous la clé `guideSkipped`.
extension SetupGuideSettings on SettingsController {
  /// Les étapes « pas concernées » de la personne du dossier [pFolderId].
  Set<GuideStep> guideSkipped(String pFolderId) {
    final vRaw = rawSetting('guideSkipped');
    final vList = vRaw is List<Object?> ? vRaw : const <Object?>[];

    return {
      for (final vOne in vList)
        if (vOne is String && vOne.startsWith('$pFolderId:'))
          ...GuideStep.values.where((pStep) => pStep.name == vOne.substring(pFolderId.length + 1)),
    };
  }

  Future<void> setGuideSkipped(String pFolderId, GuideStep pStep, {required bool pSkipped}) {
    final vRaw = rawSetting('guideSkipped');
    final vKey = '$pFolderId:${pStep.name}';
    final vList = <String>{
      if (vRaw is List<Object?>)
        for (final vOne in vRaw)
          if (vOne is String) vOne,
    };
    if (pSkipped) {
      vList.add(vKey);
    } else {
      vList.remove(vKey);
    }

    return setRawSetting('guideSkipped', vList.toList()..sort());
  }
}
