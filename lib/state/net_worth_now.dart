import '../logic/advances.dart';
import '../logic/loans.dart';
import '../logic/net_worth.dart';
import '../logic/profiles.dart';
import 'advances_store.dart';
import 'holdings_store.dart';
import 'loans_store.dart';
import 'settings_controller.dart';

/// Le patrimoine du profil affiché au jour [pNow] : placements, crédits restant dus et argent à
/// rendre à des proches.
NetWorth netWorthNow(SettingsController pSettings, DateTime pNow) {
  final vView = pSettings.profileView;
  final vDebt = inView(
    pSettings.loans,
    vView,
    (pOne) => pOne.ownerId,
  ).fold(0, (pSum, pOne) => pSum + loanState(pOne, pNow).remainingCents);
  final vHeld = advanceBalance(
    inView(pSettings.advances, vView, (pOne) => pOne.ownerId),
    pNow,
  ).iOweCents;

  return netWorthOf(
    inView(pSettings.holdings, vView, (pOne) => pOne.ownerId),
    pDebtCents: vDebt,
    pHeldCents: vHeld,
  );
}

/// Ce que chaque lieu garde pour le profil affiché, prêt à ranger dans la courbe.
Map<String, int> placeCentsNow(SettingsController pSettings) =>
    placeCents(inView(pSettings.holdings, pSettings.profileView, (pOne) => pOne.ownerId));
