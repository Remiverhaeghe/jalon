/// Regards plus fins sur les mois lus : face au même mois de l'an dernier, le mois type, ce qui fait
/// sortir un mois de l'ordinaire et les familles qui ont leur saison.
library;

import 'statement.dart';
import 'statement_categories.dart';
import 'statement_review.dart';

const _notSpending = {
  StatementCategory.savings,
  StatementCategory.income,
  StatementCategory.transfer,
};

Map<StatementCategory, int> _spent(
  Iterable<StatementLine> pLines,
  Map<String, StatementCategory> pOverrides,
) => {
  for (final vEntry in spendingByCategory(pLines, pOverrides: pOverrides).entries)
    if (!_notSpending.contains(vEntry.key)) vEntry.key: vEntry.value,
};

Map<DateTime, List<StatementLine>> _byMonth(Iterable<StatementLine> pLines) {
  final rByMonth = <DateTime, List<StatementLine>>{};
  for (final vLine in pLines) {
    rByMonth.putIfAbsent(monthOf(vLine.date), () => []).add(vLine);
  }

  return rByMonth;
}

int _median(List<int> pValues) {
  final vSorted = [...pValues]..sort();

  return vSorted[vSorted.length ~/ 2];
}

int _sum(Iterable<int> pValues) => pValues.fold(0, (pSum, pValue) => pSum + pValue);

/// Une famille face au même mois un an plus tôt.
class YearAgo {
  const YearAgo({
    required this.category,
    required this.nowCents,
    required this.beforeCents,
    required this.percent,
  });

  final StatementCategory category;
  final int nowCents;
  final int beforeCents;

  /// Écart en pour cent ; null quand la famille n'avait rien un an plus tôt.
  final int? percent;
}

/// Dépense minimale d'une famille, en centimes, pour compter dans une comparaison : 10 €.
const insightMinCents = 1000;

/// Le dernier mois de [pLines] face au même mois de l'année d'avant, famille par famille, de la plus
/// grosse à la plus petite ; vide quand l'an dernier n'est pas lu.
List<YearAgo> yearAgoComparison(
  Iterable<StatementLine> pLines, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  final vByMonth = _byMonth(pLines);
  if (vByMonth.isEmpty) {
    return const [];
  }
  final vLast = vByMonth.keys.reduce((pA, pB) => pA.isAfter(pB) ? pA : pB);
  final vBeforeLines = vByMonth[DateTime(vLast.year - 1, vLast.month)];
  if (vBeforeLines == null) {
    return const [];
  }
  final vNow = _spent(vByMonth[vLast]!, pOverrides);
  final vBefore = _spent(vBeforeLines, pOverrides);
  final rFound = <YearAgo>[
    for (final vCategory in {...vNow.keys, ...vBefore.keys})
      if ((vNow[vCategory] ?? 0) >= insightMinCents || (vBefore[vCategory] ?? 0) >= insightMinCents)
        YearAgo(
          category: vCategory,
          nowCents: vNow[vCategory] ?? 0,
          beforeCents: vBefore[vCategory] ?? 0,
          percent: (vBefore[vCategory] ?? 0) > 0
              ? (((vNow[vCategory] ?? 0) - vBefore[vCategory]!) * 100 / vBefore[vCategory]!).round()
              : null,
        ),
  ]..sort((pA, pB) => pB.nowCents.compareTo(pA.nowCents));

  return rFound;
}

/// Ce que coûte un mois ordinaire : la médiane des mois d'avant le dernier, et le dernier mois.
class TypicalMonth {
  const TypicalMonth({required this.typicalCents, required this.lastCents, required this.months});

  final int typicalCents;
  final int lastCents;

  /// Nombre de mois d'avant sur lesquels la médiane est prise.
  final int months;

  int get gapCents => lastCents - typicalCents;

  /// Écart en pour cent face au mois type ; null sans mois type.
  int? get percent => typicalCents > 0 ? (gapCents * 100 / typicalCents).round() : null;

  /// Un mois « sort de l'ordinaire » à partir de 15 % au-dessus du mois type.
  bool get unusual => (percent ?? 0) >= 15;
}

/// Au moins ce nombre de mois d'avant pour parler de mois type.
const typicalMinMonths = 3;

/// Le mois type d'après les [pMonths] mois d'avant le dernier ; null sans assez de mois.
TypicalMonth? typicalMonth(
  Iterable<StatementLine> pLines, {
  Map<String, StatementCategory> pOverrides = const {},
  int pMonths = 12,
}) {
  final vByMonth = _byMonth(pLines);
  final vMonths = vByMonth.keys.toList()..sort();
  if (vMonths.length < typicalMinMonths + 1) {
    return null;
  }
  final vBefore = vMonths.sublist(0, vMonths.length - 1);
  final vTaken = vBefore.length > pMonths ? vBefore.sublist(vBefore.length - pMonths) : vBefore;

  return TypicalMonth(
    typicalCents: _median([
      for (final vMonth in vTaken) _sum(_spent(vByMonth[vMonth]!, pOverrides).values),
    ]),
    lastCents: _sum(_spent(vByMonth[vMonths.last]!, pOverrides).values),
    months: vTaken.length,
  );
}

/// Les plus grosses dépenses du dernier mois qui ne sont pas d'un commerçant habituel au montant
/// habituel : ce qui le fait sortir de l'ordinaire. Vide quand le mois reste dans l'ordinaire.
List<StatementLine> monthTippers(
  List<StatementLine> pLines, {
  Map<String, StatementCategory> pOverrides = const {},
  int pTop = 3,
}) {
  final vTypical = typicalMonth(pLines, pOverrides: pOverrides);
  if (vTypical == null || !vTypical.unusual) {
    return const [];
  }
  final vLast = pLines
      .map((pLine) => monthOf(pLine.date))
      .reduce((pA, pB) => pA.isAfter(pB) ? pA : pB);
  final vHistory = <String, List<int>>{};
  for (final vLine in pLines) {
    if (vLine.cents < 0 && monthOf(vLine.date).isBefore(vLast)) {
      vHistory.putIfAbsent(merchantKey(vLine.label), () => []).add(-vLine.cents);
    }
  }
  // Un commerçant habituel au montant habituel ne fait pas monter le mois
  bool usual(StatementLine pLine) {
    final vPast = vHistory[merchantKey(pLine.label)];

    return vPast != null && vPast.length >= 3 && -pLine.cents <= _median(vPast) * 1.3;
  }

  final vExtra = [
    for (final vLine in pLines)
      if (vLine.cents < 0 &&
          monthOf(vLine.date) == vLast &&
          !usual(vLine) &&
          !_notSpending.contains(categorize(vLine.label, vLine.cents, pOverrides: pOverrides)))
        vLine,
  ]..sort((pA, pB) => pA.cents.compareTo(pB.cents));

  return vExtra.take(pTop).toList();
}

/// Une famille qui a sa saison : le mois de l'année où elle pèse le plus, et combien de fois sa
/// moyenne mensuelle.
class SeasonalPeak {
  const SeasonalPeak({required this.category, required this.month, required this.timesAverage});

  final StatementCategory category;

  /// Mois de l'année, de 1 à 12.
  final int month;

  /// Le pic en multiple de la moyenne mensuelle de la famille, arrondi à l'entier.
  final int timesAverage;
}

/// Au moins ce nombre de mois lus pour repérer une saison.
const seasonMinMonths = 12;

/// Les familles dont un mois de l'année dépasse d'au moins une fois et demie la moyenne, du pic le
/// plus marqué au moins marqué, [pTop] au plus. Vide sans [seasonMinMonths] mois lus.
List<SeasonalPeak> seasonalPeaks(
  Iterable<StatementLine> pLines, {
  Map<String, StatementCategory> pOverrides = const {},
  int pTop = 3,
}) {
  final vByMonth = _byMonth(pLines);
  if (vByMonth.length < seasonMinMonths) {
    return const [];
  }
  final vPerMonth = {
    for (final vEntry in vByMonth.entries) vEntry.key: _spent(vEntry.value, pOverrides),
  };
  final vCategories = {for (final vMap in vPerMonth.values) ...vMap.keys};
  final rPeaks = <(SeasonalPeak, double)>[];
  for (final vCategory in vCategories) {
    final vTotal = _sum(vPerMonth.values.map((pMap) => pMap[vCategory] ?? 0));
    final vAverage = vTotal / vByMonth.length;
    if (vAverage <= 0) {
      continue;
    }
    final vBest = <int, List<int>>{};
    for (final vEntry in vPerMonth.entries) {
      vBest.putIfAbsent(vEntry.key.month, () => []).add(vEntry.value[vCategory] ?? 0);
    }
    for (final vEntry in vBest.entries) {
      final vMean = _sum(vEntry.value) / vEntry.value.length;
      if (vMean >= insightMinCents * 3 && vMean >= vAverage * 1.5) {
        rPeaks.add((
          SeasonalPeak(
            category: vCategory,
            month: vEntry.key,
            timesAverage: (vMean / vAverage).round(),
          ),
          vMean / vAverage,
        ));
      }
    }
  }
  rPeaks.sort((pA, pB) => pB.$2.compareTo(pA.$2));
  final vSeen = <StatementCategory>{};

  return [
    for (final vPeak in rPeaks)
      if (vSeen.add(vPeak.$1.category)) vPeak.$1,
  ].take(pTop).toList();
}
