import 'settings_controller.dart';

/// Ce que l'avis d'impôt dit du foyer : revenu fiscal de référence, parts, taux de prélèvement et
/// part des loyers du conjoint. Rangé dans les réglages du téléphone.
extension TaxNoticeSettings on SettingsController {
  /// Revenu fiscal de référence lu sur l'avis d'impôt, en centimes ; 0 s'il n'est pas noté.
  int get taxIncomeCents {
    final vValue = rawSetting('taxIncome');

    return vValue is int && vValue > 0 ? vValue : 0;
  }

  /// Nombre de parts lu sur l'avis d'impôt ; 0 s'il n'est pas noté.
  double get taxParts {
    final vValue = rawSetting('taxParts');

    return vValue is num && vValue > 0 ? vValue.toDouble() : 0;
  }

  Future<void> setTaxNotice({required int pIncomeCents, required double pParts}) async {
    await setRawSetting('taxIncome', pIncomeCents < 0 ? 0 : pIncomeCents);
    await setRawSetting('taxParts', pParts < 0 ? 0 : pParts);
  }

  /// Taux de prélèvement à la source du foyer, en pourcent ; 0 s'il n'est pas noté.
  double get taxRatePercent {
    final vValue = rawSetting('taxRate');

    return vValue is num && vValue > 0 ? vValue.toDouble() : 0;
  }

  Future<void> setTaxRatePercent(double pRate) =>
      setRawSetting('taxRate', pRate < 0 ? 0 : pRate);

  /// Taux de prélèvement du conjoint, en pourcent ; 0 s'il n'est pas noté.
  double get taxRateSpousePercent {
    final vValue = rawSetting('taxRateSpouse');

    return vValue is num && vValue > 0 ? vValue.toDouble() : 0;
  }

  /// Part des loyers qui revient au conjoint, de 0 à 100 %.
  double get taxSpouseSharePercent {
    final vValue = rawSetting('taxSpouseShare');

    return vValue is num ? vValue.toDouble().clamp(0, 100).toDouble() : 0;
  }

  Future<void> setTaxSpouse({required double pRate, required double pSharePercent}) async {
    await setRawSetting('taxRateSpouse', pRate < 0 ? 0 : pRate);
    await setRawSetting('taxSpouseShare', pSharePercent.clamp(0, 100).toDouble());
  }
}
