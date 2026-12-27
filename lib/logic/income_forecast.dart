/// Revenus qui reviennent : le salaire et les entrées régulières, repérés dans les relevés, avec leur
/// jour habituel. Ils servent à prévoir le reste du mois et le solde jour par jour.
library;

import 'statement.dart';
import 'statement_categories.dart';
import 'statement_review.dart';

/// Une entrée d'argent régulière : montant médian et jour du mois habituel.
class DetectedIncome {
  const DetectedIncome({
    required this.key,
    required this.label,
    required this.cents,
    required this.day,
    required this.count,
    required this.last,
  });

  final String key;
  final String label;

  /// Montant médian, en centimes positifs.
  final int cents;

  /// Jour du mois où l'argent arrive d'habitude, de 1 à 31.
  final int day;
  final int count;
  final DateTime last;

  /// Date de l'entrée dans le mois de [pMonth] (le jour est ramené au dernier du mois s'il manque).
  DateTime dateIn(DateTime pMonth) {
    final vLastDay = DateTime(pMonth.year, pMonth.month + 1, 0).day;

    return DateTime(pMonth.year, pMonth.month, day > vLastDay ? vLastDay : day);
  }
}

/// Une entrée attendue avant la fin du mois.
class ExpectedIncome {
  const ExpectedIncome({required this.income, required this.date});

  final DetectedIncome income;
  final DateTime date;
}

/// Au moins ce nombre de mois distincts parmi les six derniers pour parler d'un revenu régulier.
const incomeMinMonths = 3;

int _median(List<int> pValues) {
  final vSorted = [...pValues]..sort();

  return vSorted[vSorted.length ~/ 2];
}

/// Les entrées régulières de [pLines] : même source, au moins [incomeMinMonths] mois sur les six
/// derniers, montants proches de la médiane (25 %). Les virements et reprises d'épargne ne sont pas
/// des revenus. Du plus gros au plus petit.
List<DetectedIncome> detectIncomes(
  Iterable<StatementLine> pLines, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  DateTime? vNewest;
  for (final vLine in pLines) {
    if (vNewest == null || vLine.date.isAfter(vNewest)) {
      vNewest = vLine.date;
    }
  }
  if (vNewest == null) {
    return const [];
  }
  final vFirstMonth = DateTime(vNewest.year, vNewest.month - 5);
  final vGroups = <String, List<StatementLine>>{};
  for (final vLine in pLines) {
    if (vLine.cents <= 0 ||
        vLine.date.isBefore(vFirstMonth) ||
        categorize(vLine.label, vLine.cents, pOverrides: pOverrides) != StatementCategory.income) {
      continue;
    }
    final vKey = merchantKey(vLine.label);
    if (vKey.isNotEmpty) {
      vGroups.putIfAbsent(vKey, () => []).add(vLine);
    }
  }
  final rFound = <DetectedIncome>[];
  for (final vEntry in vGroups.entries) {
    final vLines = [...vEntry.value]..sort((pA, pB) => pA.date.compareTo(pB.date));
    final vMonths = {for (final vLine in vLines) monthOf(vLine.date)};
    if (vMonths.length < incomeMinMonths) {
      continue;
    }
    final vMiddle = _median([for (final vLine in vLines) vLine.cents]);
    final vStable = vLines.where((pLine) => (pLine.cents - vMiddle).abs() <= vMiddle * 0.25);
    if (vStable.length < vLines.length * 0.7) {
      continue;
    }
    rFound.add(
      DetectedIncome(
        key: vEntry.key,
        label: vLines.last.label,
        cents: vMiddle,
        day: _median([for (final vLine in vLines) vLine.date.day]),
        count: vLines.length,
        last: vLines.last.date,
      ),
    );
  }
  rFound.sort((pA, pB) => pB.cents.compareTo(pA.cents));

  return rFound;
}

/// Entrées pas encore arrivées ce mois-ci : le jour habituel est après [pToday] et au plus [pLastDay],
/// et aucune ligne de la même source n'est déjà tombée dans le mois.
List<ExpectedIncome> incomesUntil(
  Iterable<DetectedIncome> pIncomes,
  Iterable<StatementLine> pLines,
  DateTime pToday,
  DateTime pLastDay,
) {
  final vMonth = DateTime(pToday.year, pToday.month);
  final vSeen = {
    for (final vLine in pLines)
      if (vLine.cents > 0 && monthOf(vLine.date) == vMonth) merchantKey(vLine.label),
  };
  final rExpected = <ExpectedIncome>[];
  for (final vIncome in pIncomes) {
    final vDate = vIncome.dateIn(vMonth);
    if (vDate.isAfter(pToday) && !vDate.isAfter(pLastDay) && !vSeen.contains(vIncome.key)) {
      rExpected.add(ExpectedIncome(income: vIncome, date: vDate));
    }
  }
  rExpected.sort((pA, pB) => pA.date.compareTo(pB.date));

  return rExpected;
}
