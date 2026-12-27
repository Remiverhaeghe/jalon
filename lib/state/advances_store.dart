import '../logic/advances.dart';
import 'settings_controller.dart';

/// Les avances entre proches, rangées dans les réglages du téléphone sous la clé `advances`.
extension AdvancesSettings on SettingsController {
  List<Advance> get advances => advancesFromJson(rawSetting('advances'));

  Future<void> setAdvance(Advance pAdvance) async {
    final vAll = advances;
    final vIndex = vAll.indexWhere((pOther) => pOther.id == pAdvance.id);
    if (vIndex >= 0) {
      vAll[vIndex] = pAdvance;
    } else {
      vAll.add(pAdvance);
    }
    await setRawSetting('advances', advancesToJson(vAll));
  }

  Future<void> removeAdvance(String pId) => setRawSetting(
    'advances',
    advancesToJson([
      for (final vOne in advances)
        if (vOne.id != pId) vOne,
    ]),
  );
}
