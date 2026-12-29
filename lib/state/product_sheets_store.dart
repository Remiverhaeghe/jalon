import '../logic/product_sheet.dart';
import 'settings_controller.dart';

/// Les fiches de placement lues sur des brochures, sous la clé `productSheets`.
extension ProductSheetsSettings on SettingsController {
  List<ProductSheet> get productSheets {
    final vRaw = rawSetting('productSheets');

    return [
      if (vRaw is List<Object?>)
        for (final vOne in vRaw)
          if (vOne is Map<String, Object?>) ProductSheet.fromJson(vOne),
    ];
  }

  /// Range [pSheet] ; une fiche du même nom est remplacée, en gardant le placement rattaché.
  Future<void> setProductSheet(ProductSheet pSheet) {
    final vOld = productSheets;
    final vSame = vOld.where((pOne) => pOne.id == pSheet.id).firstOrNull;
    final vNew = pSheet.holdingId == null ? pSheet.withHolding(vSame?.holdingId) : pSheet;

    return _save([
      for (final vOne in vOld)
        if (vOne.id != pSheet.id) vOne,
      vNew,
    ]);
  }

  Future<void> removeProductSheet(String pId) => _save([
    for (final vOne in productSheets)
      if (vOne.id != pId) vOne,
  ]);

  Future<void> linkProductSheet(String pId, String? pHoldingId) => _save([
    for (final vOne in productSheets) vOne.id == pId ? vOne.withHolding(pHoldingId) : vOne,
  ]);

  Future<void> _save(List<ProductSheet> pSheets) =>
      setRawSetting('productSheets', [for (final vOne in pSheets) vOne.toJson()]);
}
