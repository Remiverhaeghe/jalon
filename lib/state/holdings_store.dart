import '../logic/net_worth.dart';
import 'settings_controller.dart';

/// Les comptes et placements suivis, rangés dans les réglages du téléphone sous la clé `holdings`.
extension HoldingsSettings on SettingsController {
  /// Le patrimoine net relevé mois par mois, sous la clé `holdingsHistory`.
  List<NetWorthPoint> get netWorthHistory => netWorthHistoryFromJson(rawSetting('holdingsHistory'));

  Future<void> recordNetWorthNow(DateTime pNow, int pNetCents) => setRawSetting(
    'holdingsHistory',
    netWorthHistoryToJson(recordNetWorth(netWorthHistory, pNow, pNetCents)),
  );

  List<Holding> get holdings => holdingsFromJson(rawSetting('holdings'));

  Future<void> setHolding(Holding pHolding) async {
    final vAll = holdings;
    final vIndex = vAll.indexWhere((pOther) => pOther.id == pHolding.id);
    if (vIndex >= 0) {
      vAll[vIndex] = pHolding;
    } else {
      vAll.add(pHolding);
    }
    await setRawSetting('holdings', holdingsToJson(vAll));
  }

  Future<void> removeHolding(String pId) => setRawSetting(
    'holdings',
    holdingsToJson([
      for (final vOne in holdings)
        if (vOne.id != pId) vOne,
    ]),
  );
}
