import 'item.dart';
import 'statement.dart';
import 'statement_categories.dart';

/// Un paiement qui revient : repéré dans le relevé, prêt à devenir un abonnement.
class DetectedSubscription {
  const DetectedSubscription({
    required this.key,
    required this.label,
    required this.cents,
    required this.period,
    required this.count,
    required this.last,
    required this.next,
    required this.category,
    this.previousCents,
  });

  /// Clé du commerçant, la même pour tous ses paiements.
  final String key;

  /// Libellé du dernier paiement, tel que la banque l'écrit.
  final String label;

  /// Montant du dernier paiement, en centimes positifs.
  final int cents;
  final BillingPeriod period;
  final int count;
  final DateTime last;
  final DateTime next;
  final StatementCategory category;

  /// Montant du paiement d'avant quand il était différent : le prix a bougé.
  final int? previousCents;

  /// Identifiant dans un résultat : la clé du commerçant et le montant, car un même commerçant
  /// peut avoir deux paiements réguliers de montants différents.
  String get id => '$key#$cents';

  int get yearlyCents => cents * (12 ~/ period.months);
}

DateTime _addMonths(DateTime pDate, int pMonths) {
  final vIndex = pDate.year * 12 + pDate.month - 1 + pMonths;
  final vYear = vIndex ~/ 12;
  final vMonth = vIndex % 12 + 1;
  final vLast = DateTime(vYear, vMonth + 1, 0).day;

  return DateTime(vYear, vMonth, pDate.day > vLast ? vLast : pDate.day);
}

int _days(DateTime pFrom, DateTime pTo) => DateTime.utc(
  pTo.year,
  pTo.month,
  pTo.day,
).difference(DateTime.utc(pFrom.year, pFrom.month, pFrom.day)).inDays;

T _median<T extends num>(List<T> pValues) {
  final vSorted = [...pValues]..sort();

  return vSorted[vSorted.length ~/ 2];
}

BillingPeriod? _periodOf(int pDays) {
  if (pDays >= 26 && pDays <= 35) {
    return BillingPeriod.monthly;
  }
  if (pDays >= 80 && pDays <= 100) {
    return BillingPeriod.quarterly;
  }
  if (pDays >= 350 && pDays <= 380) {
    return BillingPeriod.yearly;
  }

  return null;
}

DetectedSubscription? _analyse(
  String pKey,
  List<StatementLine> pSorted,
  Map<String, StatementCategory> pOverrides,
) {
  if (pSorted.length < 2) {
    return null;
  }
  final vLast = pSorted.last;
  final vCategory = categorize(vLast.label, vLast.cents, pOverrides: pOverrides);
  if (vCategory == StatementCategory.groceries || vCategory == StatementCategory.cash) {
    return null;
  }
  final vGaps = [
    for (var vIndex = 1; vIndex < pSorted.length; vIndex++)
      _days(pSorted[vIndex - 1].date, pSorted[vIndex].date),
  ];
  final vPeriod = _periodOf(_median(vGaps));
  if (vPeriod == null) {
    return null;
  }
  final vFit = vGaps.where((pGap) => _periodOf(pGap) == vPeriod).length;
  final vNeeded = vPeriod == BillingPeriod.yearly ? 2 : 3;
  if (pSorted.length < vNeeded || vFit < vGaps.length * 0.7) {
    return null;
  }
  final vMiddle = _median([for (final vLine in pSorted) -vLine.cents]);
  final vStable = pSorted.where((pLine) => (-pLine.cents - vMiddle).abs() <= vMiddle * 0.15);
  if (vStable.length < pSorted.length * 0.8) {
    return null;
  }
  final vBefore = -pSorted[pSorted.length - 2].cents;

  return DetectedSubscription(
    key: pKey,
    label: vLast.label,
    cents: -vLast.cents,
    period: vPeriod,
    count: pSorted.length,
    last: vLast.date,
    next: _addMonths(vLast.date, vPeriod.months),
    category: vCategory,
    previousCents: vBefore != -vLast.cents ? vBefore : null,
  );
}

/// Sépare des paiements d'un même commerçant en paquets de montants proches (15 % d'écart au
/// plus d'un paiement au suivant, une fois triés par montant).
List<List<StatementLine>> _byAmount(List<StatementLine> pLines) {
  final vSorted = [...pLines]..sort((pA, pB) => pB.cents.compareTo(pA.cents));
  final rGroups = <List<StatementLine>>[];
  for (final vLine in vSorted) {
    if (rGroups.isNotEmpty) {
      final vPrevious = -rGroups.last.last.cents;
      if ((vPrevious + vLine.cents).abs() <= vPrevious * 0.15) {
        rGroups.last.add(vLine);
        continue;
      }
    }
    rGroups.add([vLine]);
  }

  return rGroups;
}

/// Repère les paiements qui reviennent : même commerçant, même rythme (mensuel, trimestriel ou
/// annuel) et montant stable à 15 % près. Trois paiements sont demandés, deux pour un rythme
/// annuel. Quand un commerçant a des montants très différents, chaque groupe de montants est
/// jugé à part (deux échéances de prêt, par exemple). Les courses et les retraits d'espèces ne
/// comptent pas. Triés du plus cher par an au moins cher.
List<DetectedSubscription> detectSubscriptions(
  Iterable<StatementLine> pLines, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  final vGroups = <String, List<StatementLine>>{};
  for (final vLine in pLines) {
    if (vLine.cents >= 0) {
      continue;
    }
    final vKey = merchantKey(vLine.label);
    if (vKey.isEmpty) {
      continue;
    }
    vGroups.putIfAbsent(vKey, () => []).add(vLine);
  }
  final rFound = <DetectedSubscription>[];
  for (final vEntry in vGroups.entries) {
    final vLines = [...vEntry.value]..sort((pA, pB) => pA.date.compareTo(pB.date));
    final vWhole = _analyse(vEntry.key, vLines, pOverrides);
    if (vWhole != null) {
      rFound.add(vWhole);
      continue;
    }
    for (final vGroup in _byAmount(vLines)) {
      if (vGroup.length == vLines.length) {
        continue;
      }
      vGroup.sort((pA, pB) => pA.date.compareTo(pB.date));
      final vPart = _analyse(vEntry.key, vGroup, pOverrides);
      if (vPart != null) {
        rFound.add(vPart);
      }
    }
  }
  rFound.sort((pA, pB) => pB.yearlyCents.compareTo(pA.yearlyCents));

  return rFound;
}

/// Ce que les paiements qui reviennent coûtent par an, en centimes.
int subscriptionsYearlyCents(Iterable<DetectedSubscription> pFound) {
  var rTotal = 0;
  for (final vFound in pFound) {
    rTotal += vFound.yearlyCents;
  }

  return rTotal;
}
