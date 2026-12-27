import '../logic/loans.dart';
import 'settings_controller.dart';

/// Les crédits suivis, rangés dans les réglages du téléphone sous la clé `loans`.
extension LoansSettings on SettingsController {
  List<Loan> get loans => loansFromJson(rawSetting('loans'));

  Future<void> setLoan(Loan pLoan) async {
    final vAll = loans;
    final vIndex = vAll.indexWhere((pOther) => pOther.id == pLoan.id);
    if (vIndex >= 0) {
      vAll[vIndex] = pLoan;
    } else {
      vAll.add(pLoan);
    }
    await setRawSetting('loans', loansToJson(vAll));
  }

  Future<void> removeLoan(String pId) => setRawSetting(
    'loans',
    loansToJson([
      for (final vOne in loans)
        if (vOne.id != pId) vOne,
    ]),
  );
}
