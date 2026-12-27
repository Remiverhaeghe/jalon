import '../logic/tax_history.dart';
import 'settings_controller.dart';

/// Les avis d'impôt saisis, rangés dans les réglages du téléphone sous la clé `taxNotices`.
extension TaxHistorySettings on SettingsController {
  List<TaxNotice> get taxNotices => taxNoticesFromJson(rawSetting('taxNotices'));

  Future<void> setTaxNoticeOfYear(TaxNotice pNotice) =>
      setRawSetting('taxNotices', taxNoticesToJson(withNotice(taxNotices, pNotice)));

  Future<void> removeTaxNoticeOfYear(int pYear) => setRawSetting(
    'taxNotices',
    taxNoticesToJson([
      for (final vOne in taxNotices)
        if (vOne.year != pYear) vOne,
    ]),
  );
}
