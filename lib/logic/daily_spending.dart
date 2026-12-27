/// Dépenses de tous les jours : paiements qui reviennent d'ici trente jours, petites sorties qui
/// se répètent dans le dernier mois lu, et commerçants où l'on dépense le plus.
library;

import 'statement.dart';
import 'statement_categories.dart';
import 'statement_recurring.dart';

/// Sous ce montant (15 €), une sortie est « petite ».
const smallSpendingCents = 1500;

/// Une petite sortie compte comme répétée à partir de ce nombre de fois dans le mois.
const smallSpendingMinCount = 3;

bool _isSpending(StatementLine pLine, Map<String, StatementCategory> pOverrides) {
  if (pLine.cents >= 0) {
    return false;
  }
  final vCategory = categorize(pLine.label, pLine.cents, pOverrides: pOverrides);

  return vCategory != StatementCategory.transfer &&
      vCategory != StatementCategory.income &&
      vCategory != StatementCategory.savings;
}

/// Paiements qui reviennent et tombent dans les [pDays] jours après [pNow] (jour compris), dans
/// l'ordre des dates.
List<DetectedSubscription> upcomingPayments(
  Iterable<DetectedSubscription> pFound,
  DateTime pNow, {
  int pDays = 30,
}) {
  final vFrom = DateTime(pNow.year, pNow.month, pNow.day);
  final vTo = vFrom.add(Duration(days: pDays));
  final vList = [
    for (final vOne in pFound)
      if (!vOne.next.isBefore(vFrom) && !vOne.next.isAfter(vTo)) vOne,
  ]..sort((pA, pB) => pA.next.compareTo(pB.next));

  return vList;
}

/// Le total des [pPayments], en centimes positifs.
int paymentsTotalCents(Iterable<DetectedSubscription> pPayments) =>
    pPayments.fold(0, (pSum, pOne) => pSum + pOne.cents);

/// Un commerçant et ce qu'on lui a payé.
class MerchantSpend {
  const MerchantSpend({
    required this.key,
    required this.label,
    required this.cents,
    required this.count,
    this.changePercent,
  });

  final String key;
  final String label;
  final int cents;
  final int count;

  /// Écart avec la moyenne mensuelle des deux mois d'avant, en pourcentage ; null sans mois avant.
  final int? changePercent;
}

class SmallLeaks {
  const SmallLeaks({
    required this.month,
    required this.totalCents,
    required this.count,
    required this.top,
  });

  final DateTime month;
  final int totalCents;
  final int count;

  /// Les commerçants qui pèsent le plus, au plus trois.
  final List<MerchantSpend> top;
}

DateTime? _lastMonth(Iterable<StatementLine> pLines) {
  DateTime? rLast;
  for (final vLine in pLines) {
    if (rLast == null || vLine.date.isAfter(rLast)) {
      rLast = vLine.date;
    }
  }

  return rLast == null ? null : DateTime(rLast.year, rLast.month);
}

bool _inMonth(StatementLine pLine, DateTime pMonth) =>
    pLine.date.year == pMonth.year && pLine.date.month == pMonth.month;

/// Les petites sorties répétées du dernier mois lu : un commerçant compte à partir de trois petites
/// sorties dans le mois. Null quand il n'y en a pas.
SmallLeaks? smallLeaks(
  Iterable<StatementLine> pLines, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  final vMonth = _lastMonth(pLines);
  if (vMonth == null) {
    return null;
  }
  final vGroups = <String, List<StatementLine>>{};
  for (final vLine in pLines) {
    if (!_inMonth(vLine, vMonth) ||
        vLine.cents <= -smallSpendingCents ||
        !_isSpending(vLine, pOverrides) ||
        categorize(vLine.label, vLine.cents, pOverrides: pOverrides) == StatementCategory.cash) {
      continue;
    }
    final vKey = merchantKey(vLine.label);
    if (vKey.isNotEmpty) {
      vGroups.putIfAbsent(vKey, () => []).add(vLine);
    }
  }
  final vTop = <MerchantSpend>[
    for (final vEntry in vGroups.entries)
      if (vEntry.value.length >= smallSpendingMinCount)
        MerchantSpend(
          key: vEntry.key,
          label: vEntry.value.first.label,
          cents: vEntry.value.fold(0, (pSum, pOne) => pSum - pOne.cents),
          count: vEntry.value.length,
        ),
  ]..sort((pA, pB) => pB.cents.compareTo(pA.cents));
  if (vTop.isEmpty) {
    return null;
  }

  return SmallLeaks(
    month: vMonth,
    totalCents: vTop.fold(0, (pSum, pOne) => pSum + pOne.cents),
    count: vTop.fold(0, (pSum, pOne) => pSum + pOne.count),
    top: vTop.take(3).toList(),
  );
}

/// Les trois commerçants où l'on a le plus dépensé dans le dernier mois lu, avec l'écart face à la
/// moyenne des deux mois d'avant. Vide sans dépense.
List<MerchantSpend> topMerchants(
  Iterable<StatementLine> pLines, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  final vMonth = _lastMonth(pLines);
  if (vMonth == null) {
    return const [];
  }
  final vBefore = [
    DateTime(vMonth.year, vMonth.month - 1),
    DateTime(vMonth.year, vMonth.month - 2),
  ];
  final vNow = <String, List<StatementLine>>{};
  final vOld = <String, int>{};
  for (final vLine in pLines) {
    if (!_isSpending(vLine, pOverrides)) {
      continue;
    }
    final vKey = merchantKey(vLine.label);
    if (vKey.isEmpty) {
      continue;
    }
    if (_inMonth(vLine, vMonth)) {
      vNow.putIfAbsent(vKey, () => []).add(vLine);
    } else if (vBefore.any((pOne) => _inMonth(vLine, pOne))) {
      vOld[vKey] = (vOld[vKey] ?? 0) - vLine.cents;
    }
  }
  final vOldMonths = vBefore.where((pOne) => pLines.any((pLine) => _inMonth(pLine, pOne))).length;
  final vList = <MerchantSpend>[
    for (final vEntry in vNow.entries)
      MerchantSpend(
        key: vEntry.key,
        label: vEntry.value.first.label,
        cents: vEntry.value.fold(0, (pSum, pOne) => pSum - pOne.cents),
        count: vEntry.value.length,
        changePercent: _change(
          vEntry.value.fold(0, (pSum, pOne) => pSum - pOne.cents),
          vOldMonths == 0 ? null : (vOld[vEntry.key] ?? 0) / vOldMonths,
        ),
      ),
  ]..sort((pA, pB) => pB.cents.compareTo(pA.cents));

  return vList.take(3).toList();
}

int? _change(int pCents, double? pAverage) {
  if (pAverage == null || pAverage <= 0) {
    return null;
  }

  return ((pCents - pAverage) * 100 / pAverage).round();
}
