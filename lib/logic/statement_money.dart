import 'statement.dart';
import 'statement_categories.dart';
import 'statement_review.dart';

/// Une ligne du tableau mois par mois : ce qui est entré, ce qui est sorti, ce qui reste.
class MonthRow {
  const MonthRow({required this.month, required this.incomeCents, required this.spentCents});

  final DateTime month;
  final int incomeCents;
  final int spentCents;

  int get leftCents => incomeCents - spentCents;
}

/// Entrées et dépenses de chaque mois couvert par [pLines], du plus ancien au plus récent. L'épargne
/// mise de côté ne compte pas comme une dépense : elle reste à soi.
List<MonthRow> monthlyTable(
  Iterable<StatementLine> pLines, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  final vByMonth = <DateTime, List<StatementLine>>{};
  for (final vLine in pLines) {
    vByMonth.putIfAbsent(monthOf(vLine.date), () => []).add(vLine);
  }
  final vMonths = vByMonth.keys.toList()..sort();

  return [
    for (final vMonth in vMonths)
      MonthRow(
        month: vMonth,
        incomeCents: incomeCents(vByMonth[vMonth]!),
        spentCents: _spent(vByMonth[vMonth]!, pOverrides),
      ),
  ];
}

int _spent(Iterable<StatementLine> pLines, Map<String, StatementCategory> pOverrides) {
  var rTotal = 0;
  for (final vEntry in spendingByCategory(pLines, pOverrides: pOverrides).entries) {
    if (vEntry.key != StatementCategory.savings) {
      rTotal += vEntry.value;
    }
  }

  return rTotal;
}

/// Un prélèvement qui a changé de montant après être resté stable.
class AmountChange {
  const AmountChange({
    required this.label,
    required this.beforeCents,
    required this.nowCents,
    required this.on,
  });

  final String label;
  final int beforeCents;
  final int nowCents;
  final DateTime on;

  int get gapCents => nowCents - beforeCents;
}

/// Écart relatif en pourcentage au-delà duquel un montant a changé, et écart minimal en centimes.
const _changePercent = 3;
const _changeMinCents = 100;

/// Les paiements du même commerçant dont les deux précédents montants étaient identiques (à 1 %) et
/// dont le dernier a bougé d'au moins 3 % et 1 €. Les courses, aux montants toujours différents,
/// ne ressortent donc pas. Les plus récents d'abord.
List<AmountChange> amountChanges(
  Iterable<StatementLine> pLines, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  final vByKey = <String, List<StatementLine>>{};
  for (final vLine in pLines) {
    if (vLine.cents >= 0 ||
        categorize(vLine.label, vLine.cents, pOverrides: pOverrides) == StatementCategory.cash) {
      continue;
    }
    final vKey = merchantKey(vLine.label);
    if (vKey.isNotEmpty) {
      vByKey.putIfAbsent(vKey, () => []).add(vLine);
    }
  }
  final rChanges = <AmountChange>[];
  for (final vLines in vByKey.values) {
    // Un seul paiement par mois : on garde le dernier du mois
    final vPerMonth = <DateTime, StatementLine>{};
    for (final vLine in vLines..sort((pA, pB) => pA.date.compareTo(pB.date))) {
      vPerMonth[monthOf(vLine.date)] = vLine;
    }
    final vLast = (vPerMonth.keys.toList()..sort()).map((pMonth) => vPerMonth[pMonth]!).toList();
    if (vLast.length < 3) {
      continue;
    }
    final vC = vLast[vLast.length - 1];
    final vB = vLast[vLast.length - 2];
    final vA = vLast[vLast.length - 3];
    final vStable = (vA.cents - vB.cents).abs() * 100 <= vB.cents.abs();
    final vGap = (vC.cents - vB.cents).abs();
    if (vStable && vGap >= _changeMinCents && vGap * 100 >= vB.cents.abs() * _changePercent) {
      rChanges.add(
        AmountChange(
          label: vC.label,
          beforeCents: -vB.cents,
          nowCents: -vC.cents,
          on: vC.date,
        ),
      );
    }
  }
  rChanges.sort((pA, pB) => pB.on.compareTo(pA.on));

  return rChanges;
}

/// Les factures d'énergie, d'eau, de téléphone et d'assurance d'une même période, cette année et un
/// an plus tôt.
class YearComparison {
  const YearComparison({
    required this.months,
    required this.thisYearCents,
    required this.lastYearCents,
  });

  /// Mois comparés (les trois derniers mois couverts).
  final List<DateTime> months;
  final int thisYearCents;
  final int lastYearCents;

  int get gapCents => thisYearCents - lastYearCents;
}

/// Compare les factures (famille « factures ») des trois derniers mois couverts avec les mêmes mois
/// un an plus tôt. Null quand les relevés ne remontent pas jusque-là.
YearComparison? billsYearOverYear(
  Iterable<StatementLine> pLines, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  final vLines = pLines.toList();
  final vMonths = ({for (final vLine in vLines) monthOf(vLine.date)}.toList()..sort());
  if (vMonths.isEmpty) {
    return null;
  }
  final vLatest = vMonths.last;
  final vRecent = [for (var vBack = 2; vBack >= 0; vBack--) DateTime(vLatest.year, vLatest.month - vBack)];
  final vBefore = [for (final vMonth in vRecent) DateTime(vMonth.year - 1, vMonth.month)];
  if (!vBefore.every(vMonths.contains)) {
    return null;
  }
  int bills(List<DateTime> pPeriod) =>
      spendingByCategory(
        vLines.where((pLine) => pPeriod.contains(monthOf(pLine.date))),
        pOverrides: pOverrides,
      )[StatementCategory.bills] ??
      0;

  return YearComparison(
    months: vRecent,
    thisYearCents: bills(vRecent),
    lastYearCents: bills(vBefore),
  );
}

/// Part de l'épargne conseillée sur les entrées, en pourcentage (règle 50/30/20, repère courant).
const savingsRulePercent = 20;

/// Mois de revenus à mettre de côté pour une épargne de précaution : de 2 à 6 (repère donné par la
/// Banque de France).
const reserveMonthsLow = 2;
const reserveMonthsHigh = 6;

/// Ce qui peut raisonnablement être mis de côté chaque mois, d'après les relevés, et la réserve
/// visée. Ce sont des repères, pas un conseil financier.
class SavingsProposal {
  const SavingsProposal({
    required this.monthlyIncomeCents,
    required this.monthlySpentCents,
    required this.ruleCents,
    required this.marginCents,
    required this.suggestedCents,
    required this.reserveLowCents,
    required this.reserveHighCents,
  });

  final int monthlyIncomeCents;
  final int monthlySpentCents;

  /// 20 % des entrées.
  final int ruleCents;

  /// Ce qui reste réellement chaque mois (entrées moins dépenses), au plus zéro en dessous.
  final int marginCents;

  /// Le plus petit des deux : on ne propose pas plus que ce qui reste.
  final int suggestedCents;
  final int reserveLowCents;
  final int reserveHighCents;

  /// Mois pour atteindre le bas de la réserve en mettant [suggestedCents] de côté ; null sans marge.
  int? get monthsToLow =>
      suggestedCents <= 0 ? null : (reserveLowCents / suggestedCents).ceil();
}

/// Proposition d'épargne d'après les moyennes mensuelles des relevés ; null sans entrée d'argent.
SavingsProposal? proposeSavings(
  Iterable<StatementLine> pLines, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  final vRows = monthlyTable(pLines, pOverrides: pOverrides);
  if (vRows.isEmpty) {
    return null;
  }
  final vIncome = (vRows.fold(0, (pSum, pRow) => pSum + pRow.incomeCents) / vRows.length).round();
  final vSpent = (vRows.fold(0, (pSum, pRow) => pSum + pRow.spentCents) / vRows.length).round();
  if (vIncome <= 0) {
    return null;
  }
  final vRule = (vIncome * savingsRulePercent / 100).round();
  final vMargin = vIncome > vSpent ? vIncome - vSpent : 0;

  return SavingsProposal(
    monthlyIncomeCents: vIncome,
    monthlySpentCents: vSpent,
    ruleCents: vRule,
    marginCents: vMargin,
    suggestedCents: vRule < vMargin ? vRule : vMargin,
    reserveLowCents: vIncome * reserveMonthsLow,
    reserveHighCents: vIncome * reserveMonthsHigh,
  );
}
