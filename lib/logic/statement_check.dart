/// Contrôle des relevés lus : paiements qui reviennent à l'identique le même jour (doublon possible,
/// par exemple un fichier lu deux fois) et mois sans aucune ligne entre le premier et le dernier.
library;

import 'statement.dart';

class StatementCheck {
  const StatementCheck({required this.duplicates, required this.missingMonths});

  /// Lignes en trop : une ligne vue trois fois compte pour deux.
  final int duplicates;

  /// Mois sans aucune ligne, entre le premier et le dernier mois lus.
  final List<DateTime> missingMonths;

  bool get ok => duplicates == 0 && missingMonths.isEmpty;
}

/// Le contrôle de [pLines] ; null avec moins de deux lignes, car il n'y a rien à comparer.
StatementCheck? checkStatements(Iterable<StatementLine> pLines) {
  final vLines = pLines.toList();
  if (vLines.length < 2) {
    return null;
  }
  final vSeen = <String>{};
  var vDuplicates = 0;
  final vMonths = <int>{};
  for (final vLine in vLines) {
    final vKey =
        '${vLine.date.year}-${vLine.date.month}-${vLine.date.day}|${vLine.cents}|${vLine.label}';
    if (!vSeen.add(vKey)) {
      vDuplicates++;
    }
    vMonths.add(vLine.date.year * 12 + vLine.date.month - 1);
  }
  final vFirst = vMonths.reduce((pA, pB) => pA < pB ? pA : pB);
  final vLast = vMonths.reduce((pA, pB) => pA > pB ? pA : pB);
  final vMissing = [
    for (var vIndex = vFirst; vIndex <= vLast; vIndex++)
      if (!vMonths.contains(vIndex)) DateTime(vIndex ~/ 12, vIndex % 12 + 1),
  ];

  return StatementCheck(duplicates: vDuplicates, missingMonths: vMissing);
}
