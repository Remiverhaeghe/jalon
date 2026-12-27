/// Analyse par compte et prévision de fin de mois, à partir des opérations lues.
library;

import 'statement.dart';
import 'income_forecast.dart';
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
    this.periodNetCents = 0,
    this.monthCount = 1,
  });

  final String name;
  final DateTime month;
  final int incomeCents;
  final int spentCents;

  /// Variation du compte sur toute la période lue (entrées moins sorties de tous les mois).
  final int periodNetCents;

  /// Nombre de mois couverts par les relevés de ce compte.
  final int monthCount;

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
        periodNetCents: pByAccount[vName]!.fold(0, (pSum, pLine) => pSum + pLine.cents),
        monthCount: vTable.length,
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
    this.expectedIncomeCents = 0,
  });

  final int incomeCents;

  /// Revenus réguliers pas encore arrivés ce mois-ci, à leur jour habituel.
  final int expectedIncomeCents;
  final int spentCents;

  /// Total des paiements qui reviennent d'ici la fin du mois.
  final int upcomingCents;
  final int upcomingCount;
  final int daysLeft;

  int get projectedLeftCents => incomeCents + expectedIncomeCents - spentCents - upcomingCents;

  /// Ce qu'on peut encore dépenser par jour jusqu'à la fin du mois ; négatif quand le mois est déjà
  /// dépassé. Sans jour restant, le reste entier.
  int get perDayCents =>
      daysLeft <= 0 ? projectedLeftCents : (projectedLeftCents / daysLeft).round();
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
  final vUpcoming = detectSubscriptions(
    pLines,
    pOverrides: pOverrides,
  ).where((pFound) => pFound.next.isAfter(vToday) && !pFound.next.isAfter(vLastDay)).toList();

  return MonthForecast(
    incomeCents: vRow.first.incomeCents,
    spentCents: vRow.first.spentCents,
    upcomingCents: vUpcoming.fold(0, (pSum, pFound) => pSum + pFound.cents),
    upcomingCount: vUpcoming.length,
    daysLeft: vLastDay.day - pNow.day,
    expectedIncomeCents: incomesUntil(
      detectIncomes(pLines, pOverrides: pOverrides),
      pLines,
      vToday,
      vLastDay,
    ).fold(0, (pSum, pExpected) => pSum + pExpected.income.cents),
  );
}

/// Ce que l'année donne au rythme des mois lus : dépenses et revenus de l'année, et leur total
/// estimé en tenant le rythme mensuel moyen jusqu'en décembre.
class YearForecast {
  const YearForecast({
    required this.monthsRead,
    required this.spentSoFarCents,
    required this.projectedSpentCents,
    required this.projectedIncomeCents,
  });

  final int monthsRead;
  final int spentSoFarCents;
  final int projectedSpentCents;
  final int projectedIncomeCents;

  int get projectedLeftCents => projectedIncomeCents - projectedSpentCents;
}

/// Prévision de l'année de [pNow] d'après au moins deux mois lus ; null sinon. Le mois en cours,
/// incomplet, ne sert pas à la moyenne.
YearForecast? yearForecast(
  List<StatementLine> pLines,
  DateTime pNow, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  final vRows = monthlyTable(
    pLines,
    pOverrides: pOverrides,
  ).where((pRow) => pRow.month.year == pNow.year).toList();
  final vFull = vRows.where((pRow) => pRow.month.month < pNow.month).toList();
  if (vFull.length < 2) {
    return null;
  }
  int sum(Iterable<int> pValues) => pValues.fold(0, (pTotal, pValue) => pTotal + pValue);

  return YearForecast(
    monthsRead: vFull.length,
    spentSoFarCents: sum(vRows.map((pRow) => pRow.spentCents)),
    projectedSpentCents: (sum(vFull.map((pRow) => pRow.spentCents)) / vFull.length * 12).round(),
    projectedIncomeCents: (sum(vFull.map((pRow) => pRow.incomeCents)) / vFull.length * 12).round(),
  );
}
