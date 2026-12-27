/// Lignes à ranger d'un geste : celles que l'analyse ne sait pas classer seule et qui pèsent assez
/// pour fausser les totaux (un gros virement, une grosse dépense sans famille).
library;

import 'statement.dart';
import 'statement_categories.dart';
import 'statement_transfers.dart';

/// Montant minimal, en centimes, au-dessous duquel une ligne douteuse ne vaut pas la question : 50 €.
const sortMinCents = 5000;

/// Un commerçant à ranger : un libellé en exemple, le total des lignes et leur nombre.
class SortCandidate {
  const SortCandidate({
    required this.key,
    required this.label,
    required this.totalCents,
    required this.count,
  });

  final String key;
  final String label;

  /// Somme des montants absolus, en centimes.
  final int totalCents;
  final int count;
}

/// Au plus [pTake] commerçants à ranger, du plus lourd au plus léger : des lignes d'au moins
/// [sortMinCents], sans famille connue (« autre ») ou parlant d'un virement sans que l'utilisateur
/// ait tranché. Un commerçant déjà rangé par l'utilisateur ne revient pas.
List<SortCandidate> linesToSort(
  Iterable<StatementLine> pLines, {
  Map<String, StatementCategory> pOverrides = const {},
  int pTake = 5,
}) {
  final vTotals = <String, int>{};
  final vCounts = <String, int>{};
  final vLabels = <String, String>{};
  for (final vLine in pLines) {
    final vKey = merchantKey(vLine.label);
    if (vKey.isEmpty || pOverrides.containsKey(vKey) || vLine.cents.abs() < sortMinCents) {
      continue;
    }
    final vCategory = categorize(vLine.label, vLine.cents, pOverrides: pOverrides);
    final vDoubtful =
        vCategory == StatementCategory.other ||
        (looksLikeTransfer(vLine.label) &&
            vCategory != StatementCategory.savings &&
            vCategory != StatementCategory.transfer);
    if (!vDoubtful) {
      continue;
    }
    vTotals[vKey] = (vTotals[vKey] ?? 0) + vLine.cents.abs();
    vCounts[vKey] = (vCounts[vKey] ?? 0) + 1;
    vLabels.putIfAbsent(vKey, () => vLine.label);
  }
  final vKeys = vTotals.keys.toList()..sort((pA, pB) => vTotals[pB]!.compareTo(vTotals[pA]!));

  return [
    for (final vKey in vKeys.take(pTake))
      SortCandidate(
        key: vKey,
        label: vLabels[vKey]!,
        totalCents: vTotals[vKey]!,
        count: vCounts[vKey]!,
      ),
  ];
}
