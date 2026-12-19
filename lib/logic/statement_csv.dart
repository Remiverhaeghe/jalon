import 'csv.dart';
import 'item.dart';
import 'statement.dart';

/// Les lignes d'un relevé en CSV pour un tableur ou le comptable (séparateur point-virgule, montants
/// à la virgule, du plus ancien au plus récent) : date, libellé, montant (négatif pour une sortie).
String exportStatementCsv(Iterable<StatementLine> pLines) {
  final vSorted = [...pLines]..sort((pA, pB) => pA.date.compareTo(pB.date));
  final rLines = <String>['date;libelle;montant'];
  for (final vLine in vSorted) {
    final vAbs = vLine.cents.abs();
    final vCents = (vAbs % 100).toString().padLeft(2, '0');
    rLines.add(
      [
        dateToJson(vLine.date),
        csvCell(vLine.label),
        '${vLine.cents < 0 ? '-' : ''}${vAbs ~/ 100},$vCents',
      ].join(';'),
    );
  }

  return '${rLines.join('\n')}\n';
}
