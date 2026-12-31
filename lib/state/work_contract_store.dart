import '../logic/work_contract.dart';
import 'settings_controller.dart';

const _key = 'workContracts';

/// Le contrat de travail lu pour [pOwnerId] ; null quand aucun n'a été lu.
WorkContract? workContractOf(SettingsController pSettings, String pOwnerId) {
  final vRaw = pSettings.rawSetting(_key);
  if (vRaw is Map<String, Object?> && vRaw[pOwnerId] is Map<String, Object?>) {
    return WorkContract.fromJson(vRaw[pOwnerId]! as Map<String, Object?>);
  }

  return null;
}

/// Garde [pContract] pour [pOwnerId] ; rend ce qu'il faut pour revenir en arrière (l'ancien contrat
/// ou son absence).
Future<Future<void> Function()> setWorkContract(
  SettingsController pSettings,
  String pOwnerId,
  WorkContract pContract,
) async {
  final vRaw = pSettings.rawSetting(_key);
  final vAll = <String, Object?>{if (vRaw is Map<String, Object?>) ...vRaw};
  final vBefore = vAll[pOwnerId];
  vAll[pOwnerId] = pContract.toJson();
  await pSettings.setRawSetting(_key, vAll);

  return () async {
    final vNow = pSettings.rawSetting(_key);
    final vBack = <String, Object?>{if (vNow is Map<String, Object?>) ...vNow};
    if (vBefore == null) {
      vBack.remove(pOwnerId);
    } else {
      vBack[pOwnerId] = vBefore;
    }
    await pSettings.setRawSetting(_key, vBack);
  };
}
