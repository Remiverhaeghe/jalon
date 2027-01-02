import 'statement.dart';
import 'statement_review.dart';

/// Les mois qui ont des lignes, du plus ancien au plus récent (le premier jour de chaque mois).
List<DateTime> statementMonths(List<StatementLine> pLines) =>
    ({for (final vLine in pLines) monthOf(vLine.date)}.toList()..sort());

/// Tous les mois de [pFirst] à [pLast], y compris ceux sans relevé.
List<DateTime> monthsBetween(DateTime pFirst, DateTime pLast) => [
  for (
    var vMonth = monthOf(pFirst);
    !vMonth.isAfter(pLast);
    vMonth = DateTime(vMonth.year, vMonth.month + 1)
  )
    vMonth,
];

/// Les lignes des mois choisis ; toutes les lignes quand aucun mois choisi n'est présent.
List<StatementLine> linesOfMonths(List<StatementLine> pLines, Set<DateTime> pMonths) {
  final vKept = [
    for (final vLine in pLines)
      if (pMonths.contains(monthOf(vLine.date))) vLine,
  ];

  return vKept.isEmpty ? pLines : vKept;
}
