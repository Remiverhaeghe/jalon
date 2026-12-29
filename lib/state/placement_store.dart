import '../logic/placement.dart';
import 'settings_controller.dart';

/// Les réglages de « Où placer mon argent », rangés dans les réglages du téléphone : dépenses par
/// mois, droit au LEP, long terme, et les taux réglés à la main.
extension PlacementSettings on SettingsController {
  /// Dépenses mensuelles saisies, en centimes ; 0 sans saisie.
  int get placementSpentCents {
    final vValue = rawSetting('placementSpent');

    return vValue is int && vValue > 0 ? vValue : 0;
  }

  Future<void> setPlacementSpent(int pCents) =>
      setRawSetting('placementSpent', pCents > 0 ? pCents : null);

  /// Versement mensuel prévu pour la projection, en centimes ; 0 sans saisie.
  int get placementMonthlyCents {
    final vValue = rawSetting('placementMonthly');

    return vValue is int && vValue > 0 ? vValue : 0;
  }

  Future<void> setPlacementMonthly(int pCents) =>
      setRawSetting('placementMonthly', pCents > 0 ? pCents : null);

  bool get placementLep => rawSetting('placementLep') == true;

  Future<void> setPlacementLep(bool pValue) => setRawSetting('placementLep', pValue ? true : null);

  bool get placementLongTerm => rawSetting('placementLong') == true;

  Future<void> setPlacementLongTerm(bool pValue) =>
      setRawSetting('placementLong', pValue ? true : null);

  /// Les taux : ceux réglés à la main par produit, sinon ceux de [defaultRates].
  List<RateOption> get placementRates {
    final vSaved = rawSetting('placementRates');
    final vMap = vSaved is Map ? vSaved : const {};

    return [
      for (final vRate in defaultRates)
        vMap[vRate.product.name] is int
            ? vRate.withRate((vMap[vRate.product.name] as int).clamp(0, 2000))
            : vRate,
    ];
  }

  Future<void> setPlacementRate(SavingsProduct pProduct, int pRateBp) {
    final vSaved = rawSetting('placementRates');
    final vMap = <String, Object?>{if (vSaved is Map) ...vSaved.cast<String, Object?>()};
    vMap[pProduct.name] = pRateBp;

    return setRawSetting('placementRates', vMap);
  }

  /// Ce qui est déjà placé, par produit, d'après le nom des comptes suivis dans le patrimoine.
  Map<SavingsProduct, int> placementHeld(List<({String name, int cents})> pAccounts) {
    final vHeld = <SavingsProduct, int>{};
    for (final vAccount in pAccounts) {
      final vProduct = productOfName(vAccount.name);
      if (vProduct != null) {
        vHeld[vProduct] = (vHeld[vProduct] ?? 0) + vAccount.cents;
      }
    }

    return vHeld;
  }
}
