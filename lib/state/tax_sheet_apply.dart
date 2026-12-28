import '../logic/tax_history.dart';
import '../logic/tax_notice.dart';
import 'settings_controller.dart';
import 'tax_history_store.dart';
import 'tax_notice_settings.dart';

/// Reprend un avis d'impôt lu dans le suivi : l'avis de l'année (revenu et impôt) et, quand il est
/// le plus récent, le revenu fiscal de référence que l'appli garde pour le budget. Rien n'est
/// effacé : un avis plus ancien ne remplace pas le revenu fiscal de référence d'un avis plus récent,
/// et les parts déjà notées restent. Vrai quand quelque chose a été repris.
Future<bool> applyTaxSheet(SettingsController pSettings, TaxSheet pSheet) async {
  var vDone = false;
  final vYear = pSheet.year;
  final vIncome = taxSheetIncome(pSheet);
  final vTax = pSheet.netTaxCents;
  if (vYear != null && vIncome != null && vTax != null) {
    await pSettings.setTaxNoticeOfYear(
      TaxNotice(year: vYear, incomeCents: vIncome, taxCents: vTax),
    );
    vDone = true;
  }
  final vReference = pSheet.referenceIncomeCents;
  if (vReference != null && _isLatest(pSettings, vYear)) {
    await pSettings.setTaxNotice(pIncomeCents: vReference, pParts: pSettings.taxParts);
    vDone = true;
  }

  return vDone;
}

/// L'avis de l'année [pYear] est-il le plus récent connu ? Sans année lue, on le suppose.
bool _isLatest(SettingsController pSettings, int? pYear) {
  if (pYear == null) {
    return true;
  }

  return pSettings.taxNotices.every((pNotice) => pNotice.year <= pYear);
}
