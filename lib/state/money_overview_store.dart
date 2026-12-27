import '../logic/advances.dart';
import '../logic/loans.dart';
import '../logic/money_overview.dart';
import '../logic/month_cap.dart';
import '../logic/net_worth.dart';
import '../logic/profiles.dart';
import 'advances_store.dart';
import 'holdings_store.dart';
import 'loans_store.dart';
import 'settings_controller.dart';

/// La vue d'ensemble de l'argent à la date [pNow], d'après les réglages du téléphone.
extension MoneyOverviewSettings on SettingsController {
  MoneyOverview moneyOverviewAt(DateTime pNow) {
    final vHoldings = inView(holdings, profileView, (pOne) => pOne.ownerId);
    final vDebt = inView(
      loans,
      profileView,
      (pOne) => pOne.ownerId,
    ).fold(0, (pSum, pOne) => pSum + loanState(pOne, pNow).remainingCents);

    final vHeld = advanceBalance(
      inView(advances, profileView, (pOne) => pOne.ownerId),
      pNow,
    ).iOweCents;

    return MoneyOverview(
      cap: currentCap(MonthCap.fromJson(rawSetting(monthCapKey)), pNow),
      netCents: netWorthOf(vHoldings, pDebtCents: vDebt, pHeldCents: vHeld).netCents,
      debtCents: vDebt,
      goalCents: netWorthGoalCents,
      heldCents: vHeld,
    );
  }
}
