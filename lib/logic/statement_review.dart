import 'due.dart';
import 'item.dart';
import 'statement.dart';
import 'statement_categories.dart';
import 'statement_recurring.dart';

/// Abonnements saisis (en cours) dont aucun prélèvement ne se retrouve dans le relevé : sans doute
/// résiliés ou prélevés ailleurs. Rien n'est dit quand le relevé est trop court pour en juger
/// (un mois et demi pour un paiement mensuel, un an pour un annuel).
List<JalonItem> unseenSubscriptions(Iterable<JalonItem> pItems, Iterable<StatementLine> pLines) {
  final vDates = pLines.map((pLine) => pLine.date).toList()..sort();
  if (vDates.isEmpty) {
    return [];
  }
  final vSpan = vDates.last.difference(vDates.first).inDays;
  final vTexts = [
    for (final vLine in pLines)
      if (vLine.cents < 0) normalizeLabel(vLine.label).split(' ').toSet(),
  ];
  final rUnseen = <JalonItem>[];
  for (final vItem in pItems) {
    final vPeriod = vItem.period;
    if (vItem.family != DueFamily.subscription || vItem.stopped || vPeriod == null) {
      continue;
    }
    if (vSpan < vPeriod.months * 30 + 25) {
      continue;
    }
    final vWords = normalizeLabel(vItem.name).split(' ').where((pWord) => pWord.length > 2);
    if (vWords.isEmpty) {
      continue;
    }
    if (!vTexts.any((pText) => vWords.every(pText.contains))) {
      rUnseen.add(vItem);
    }
  }

  return rUnseen;
}

/// Deux prélèvements du même commerçant, du même montant, à quelques jours d'écart.
class DuplicateCharge {
  const DuplicateCharge({required this.first, required this.second});

  final StatementLine first;
  final StatementLine second;
}

/// Prélèvements qui ressemblent à un doublon : même commerçant et même montant (au moins
/// [pMinCents]) à [pDays] jours d'écart au plus. Les courses, les espèces et le transport, où
/// deux achats identiques sont normaux, sont écartés.
List<DuplicateCharge> duplicateCharges(
  Iterable<StatementLine> pLines, {
  int pMinCents = 500,
  int pDays = 3,
}) {
  final vGroups = <String, List<StatementLine>>{};
  for (final vLine in pLines) {
    if (vLine.cents > -pMinCents) {
      continue;
    }
    final vCategory = categorize(vLine.label, vLine.cents);
    if (vCategory == StatementCategory.groceries ||
        vCategory == StatementCategory.cash ||
        vCategory == StatementCategory.transport) {
      continue;
    }
    vGroups.putIfAbsent('${merchantKey(vLine.label)}|${vLine.cents}', () => []).add(vLine);
  }
  final rFound = <DuplicateCharge>[];
  for (final vLines in vGroups.values) {
    vLines.sort((pA, pB) => pA.date.compareTo(pB.date));
    for (var vIndex = 1; vIndex < vLines.length; vIndex++) {
      final vGap = vLines[vIndex].date.difference(vLines[vIndex - 1].date).inDays;
      if (vGap <= pDays) {
        rFound.add(DuplicateCharge(first: vLines[vIndex - 1], second: vLines[vIndex]));
      }
    }
  }
  rFound.sort((pA, pB) => pA.first.date.compareTo(pB.first.date));

  return rFound;
}

/// Premier jour du mois d'une date.
DateTime monthOf(DateTime pDate) => DateTime(pDate.year, pDate.month);

/// Dépenses par famille, mois par mois (clé : le premier du mois), du plus ancien au plus récent.
Map<DateTime, Map<StatementCategory, int>> spendingByMonth(
  Iterable<StatementLine> pLines, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  final vByMonth = <DateTime, List<StatementLine>>{};
  for (final vLine in pLines) {
    vByMonth.putIfAbsent(monthOf(vLine.date), () => []).add(vLine);
  }
  final vMonths = vByMonth.keys.toList()..sort();

  return {
    for (final vMonth in vMonths)
      vMonth: spendingByCategory(vByMonth[vMonth]!, pOverrides: pOverrides),
  };
}

/// Une famille dont la dépense du dernier mois dépasse sa moyenne des mois d'avant.
class CategoryTrend {
  const CategoryTrend({
    required this.category,
    required this.lastCents,
    required this.averageCents,
  });

  final StatementCategory category;
  final int lastCents;
  final int averageCents;

  int get gapCents => lastCents - averageCents;
}

/// Les familles qui montent : le dernier mois dépasse la moyenne des précédents d'au moins 20 %
/// et de [pMinGapCents]. Il faut deux mois au moins ; les plus fortes hausses d'abord.
List<CategoryTrend> risingCategories(
  Map<DateTime, Map<StatementCategory, int>> pByMonth, {
  int pMinGapCents = 2000,
}) {
  if (pByMonth.length < 2) {
    return [];
  }
  final vMonths = pByMonth.keys.toList()..sort();
  final vLast = pByMonth[vMonths.last]!;
  final vBefore = vMonths.sublist(0, vMonths.length - 1);
  final rTrends = <CategoryTrend>[];
  for (final vEntry in vLast.entries) {
    var vSum = 0;
    for (final vMonth in vBefore) {
      vSum += pByMonth[vMonth]![vEntry.key] ?? 0;
    }
    final vAverage = (vSum / vBefore.length).round();
    final vGap = vEntry.value - vAverage;
    if (vGap >= pMinGapCents && vEntry.value >= vAverage * 1.2) {
      rTrends.add(
        CategoryTrend(category: vEntry.key, lastCents: vEntry.value, averageCents: vAverage),
      );
    }
  }
  rTrends.sort((pA, pB) => pB.gapCents.compareTo(pA.gapCents));

  return rTrends;
}

/// Ce qui reste d'un mois : les entrées moins les paiements réguliers (en équivalent mensuel).
class LeftToLive {
  const LeftToLive({required this.incomeCents, required this.fixedCents});

  final int incomeCents;
  final int fixedCents;

  int get leftCents => incomeCents - fixedCents;
}

/// Reste à vivre d'un mois : les entrées d'argent du mois [pMonth], moins le coût mensuel moyen
/// des paiements qui reviennent ([pFound]).
LeftToLive leftToLive(
  Iterable<StatementLine> pLines,
  Iterable<DetectedSubscription> pFound,
  DateTime pMonth,
) {
  var vIncome = 0;
  for (final vLine in pLines) {
    if (vLine.cents > 0 && monthOf(vLine.date) == monthOf(pMonth)) {
      vIncome += vLine.cents;
    }
  }
  final vFixed = (subscriptionsYearlyCents(pFound) / 12).round();

  return LeftToLive(incomeCents: vIncome, fixedCents: vFixed);
}

/// Les échéances de prêt parmi les paiements repérés : un libellé qui contient « prêt ».
List<DetectedSubscription> detectedLoans(Iterable<DetectedSubscription> pFound) => [
  for (final vFound in pFound)
    if (normalizeLabel(vFound.label).split(' ').contains('pret')) vFound,
];

/// Où en est un budget : ce qui est dépensé, le plafond et la part consommée.
class BudgetStatus {
  const BudgetStatus({required this.category, required this.spentCents, required this.limitCents});

  final StatementCategory category;
  final int spentCents;
  final int limitCents;

  double get ratio => limitCents <= 0 ? 0 : spentCents / limitCents;
  bool get warning => ratio >= 0.8 && ratio < 1;
  bool get over => ratio >= 1;
}

/// État de chaque budget ([pLimits], plafond mensuel par famille) pour le mois [pMonth].
List<BudgetStatus> budgetStatuses(
  Iterable<StatementLine> pLines,
  Map<StatementCategory, int> pLimits,
  DateTime pMonth, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  final vMonthLines = pLines.where((pLine) => monthOf(pLine.date) == monthOf(pMonth));
  final vSpent = spendingByCategory(vMonthLines, pOverrides: pOverrides);

  return [
    for (final vEntry in pLimits.entries)
      BudgetStatus(
        category: vEntry.key,
        spentCents: vSpent[vEntry.key] ?? 0,
        limitCents: vEntry.value,
      ),
  ];
}

/// Réunit plusieurs relevés qui se recouvrent sans compter deux fois une même opération : pour
/// chaque opération (jour, libellé, montant), on garde le plus grand nombre d'exemplaires vu dans
/// un seul fichier, ce qui conserve deux achats identiques d'un même jour.
List<StatementLine> mergeStatements(Iterable<List<StatementLine>> pFiles) {
  final vKept = <String, List<StatementLine>>{};
  for (final vFile in pFiles) {
    final vCounts = <String, List<StatementLine>>{};
    for (final vLine in vFile) {
      vCounts
          .putIfAbsent('${dateToJson(vLine.date)}|${vLine.label}|${vLine.cents}', () => [])
          .add(vLine);
    }
    for (final vEntry in vCounts.entries) {
      if ((vKept[vEntry.key]?.length ?? 0) < vEntry.value.length) {
        vKept[vEntry.key] = vEntry.value;
      }
    }
  }
  final rLines = [for (final vGroup in vKept.values) ...vGroup]
    ..sort((pA, pB) => pA.date.compareTo(pB.date));

  return rLines;
}

/// Les choix de famille de l'utilisateur, en JSON : clé de commerçant vers nom de la famille.
Map<String, Object?> rulesToJson(Map<String, StatementCategory> pRules) => {
  for (final vEntry in pRules.entries) vEntry.key: vEntry.value.name,
};

/// Relit des choix de famille ; ignore ceux dont la famille est inconnue.
Map<String, StatementCategory> rulesFromJson(Object? pJson) {
  final rRules = <String, StatementCategory>{};
  if (pJson is! Map<String, Object?>) {
    return rRules;
  }
  for (final vEntry in pJson.entries) {
    for (final vCategory in StatementCategory.values) {
      if (vCategory.name == vEntry.value) {
        rRules[vEntry.key] = vCategory;
      }
    }
  }

  return rRules;
}

/// Les budgets par famille, en JSON : nom de la famille vers plafond en centimes.
Map<String, Object?> budgetsToJson(Map<StatementCategory, int> pBudgets) => {
  for (final vEntry in pBudgets.entries) vEntry.key.name: vEntry.value,
};

/// Relit des budgets ; ignore les familles inconnues et les plafonds nuls ou négatifs.
Map<StatementCategory, int> budgetsFromJson(Object? pJson) {
  final rBudgets = <StatementCategory, int>{};
  if (pJson is! Map<String, Object?>) {
    return rBudgets;
  }
  for (final vCategory in StatementCategory.values) {
    final vValue = pJson[vCategory.name];
    if (vValue is int && vValue > 0) {
      rBudgets[vCategory] = vValue;
    }
  }

  return rBudgets;
}
