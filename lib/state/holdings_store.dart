import '../logic/net_worth.dart';
import 'settings_controller.dart';

/// Les comptes et placements suivis, rangés dans les réglages du téléphone sous la clé `holdings`.
extension HoldingsSettings on SettingsController {
  /// Le patrimoine net relevé mois par mois, sous la clé `holdingsHistory`.
  List<NetWorthPoint> get netWorthHistory => netWorthHistoryFromJson(rawSetting('holdingsHistory'));

  Future<void> recordNetWorthNow(
    DateTime pNow,
    int pNetCents, {
    Map<String, int> pPlaces = const {},
  }) => setRawSetting(
    'holdingsHistory',
    netWorthHistoryToJson(recordNetWorth(netWorthHistory, pNow, pNetCents, pPlaces: pPlaces)),
  );

  /// Objectif de patrimoine net en centimes ; 0 quand il n'y en a pas.
  int get netWorthGoalCents {
    final vValue = rawSetting('holdingsGoal');

    return vValue is int && vValue > 0 ? vValue : 0;
  }

  Future<void> setNetWorthGoal(int? pCents) =>
      setRawSetting('holdingsGoal', pCents == null || pCents <= 0 ? null : pCents);

  List<Holding> get holdings => holdingsFromJson(rawSetting('holdings'));

  /// Enregistre un compte ; sans date de mise à jour, il prend celle d'aujourd'hui.
  Future<void> setHolding(Holding pSaved) async {
    final pHolding = pSaved.updatedOn == null ? pSaved.stamped(DateTime.now()) : pSaved;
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
