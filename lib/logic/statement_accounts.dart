/// Analyse par compte et prévision de fin de mois, à partir des opérations lues.
library;

import 'statement.dart';
import 'statement_categories.dart';
import 'statement_money.dart';
import 'statement_recurring.dart';

/// Dernier mois d'un compte : ce qui est entré, sorti, et la part des revenus gardée.
class AccountSummary {
  const AccountSummary({
    required this.name,
    required this.month,
    required this.incomeCents,
    required this.spentCents,
  });

  final String name;
  final DateTime month;
  final int incomeCents;
  final int spentCents;

  int get leftCents => incomeCents - spentCents;

  /// Part des revenus gardée ; null sans revenu ce mois-là.
  int? get keptPercent => incomeCents > 0 ? (leftCents * 100 / incomeCents).round() : null;
}

/// Une synthèse par compte de [pByAccount] (nom du compte → opérations), classées par nom ; les
/// comptes sans opération sont ignorés.
List<AccountSummary> accountSummaries(
  Map<String, List<StatementLine>> pByAccount, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  final vNames = pByAccount.keys.toList()..sort();
  final vResult = <AccountSummary>[];
  for (final vName in vNames) {
    final vTable = monthlyTable(pByAccount[vName]!, pOverrides: pOverrides);
    if (vTable.isEmpty) {
      continue;
    }
    final vLast = vTable.last;
    vResult.add(
      AccountSummary(
        name: vName,
        month: vLast.month,
        incomeCents: vLast.incomeCents,
        spentCents: vLast.spentCents,
      ),
    );
  }

  return vResult;
}

/// Reste estimé du mois en cours : ce qui est entré, ce qui est déjà sorti, et les paiements qui
/// reviennent encore avant la fin du mois.
class MonthForecast {
  const MonthForecast({
    required this.incomeCents,
    required this.spentCents,
    required this.upcomingCents,
    required this.upcomingCount,
    required this.daysLeft,
  });

  final int incomeCents;
  final int spentCents;

  /// Total des paiements qui reviennent d'ici la fin du mois.
  final int upcomingCents;
  final int upcomingCount;
  final int daysLeft;

  int get projectedLeftCents => incomeCents - spentCents - upcomingCents;
}

/// Prévision pour le mois de [pNow] quand les opérations lues en contiennent ; null sinon, ou au
/// dernier jour du mois.
MonthForecast? monthForecast(
  List<StatementLine> pLines,
  DateTime pNow, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  final vMonth = DateTime(pNow.year, pNow.month);
  final vLastDay = DateTime(pNow.year, pNow.month + 1, 0);
  if (pNow.day >= vLastDay.day) {
    return null;
  }
  final vRow = monthlyTable(pLines, pOverrides: pOverrides).where((pRow) => pRow.month == vMonth);
  if (vRow.isEmpty) {
    return null;
  }
  final vToday = DateTime(pNow.year, pNow.month, pNow.day);
  final vUpcoming = detectSubscriptions(pLines, pOverrides: pOverrides)
      .where((pFound) => pFound.next.isAfter(vToday) && !pFound.next.isAfter(vLastDay))
      .toList();

  return MonthForecast(
    incomeCents: vRow.first.incomeCents,
    spentCents: vRow.first.spentCents,
    upcomingCents: vUpcoming.fold(0, (pSum, pFound) => pSum + pFound.cents),
    upcomingCount: vUpcoming.length,
    daysLeft: vLastDay.day - pNow.day,
  );
}
