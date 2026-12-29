import '../logic/loan_alert.dart';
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

  /// Taux moyen du marché pour juger un crédit, en points de base ; celui du code tant qu'il n'est
  /// pas changé.
  int get marketRateBp {
    final vRaw = rawSetting('marketRate');

    return vRaw is int && vRaw > 0 ? vRaw : marketLoanRateBp;
  }

  Future<void> setMarketRateBp(int pBp) => setRawSetting('marketRate', pBp);

  Future<void> removeLoan(String pId) => setRawSetting(
    'loans',
    loansToJson([
      for (final vOne in loans)
        if (vOne.id != pId) vOne,
    ]),
  );
}
