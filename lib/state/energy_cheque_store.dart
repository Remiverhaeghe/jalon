import '../logic/energy_cheque.dart';
import 'settings_controller.dart';

/// Les chèques énergie suivis (envois, montants, déductions vues sur les factures), rangés dans
/// les réglages du téléphone sous la clé `energyCheques`.
extension EnergyChequeSettings on SettingsController {
  ChequeBook get chequeBook => ChequeBook.fromJson(rawSetting('energyCheques'));

  Future<void> setChequeBook(ChequeBook pBook) => setRawSetting('energyCheques', pBook.toJson());
}
