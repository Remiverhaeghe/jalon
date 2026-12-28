/// À-faire « payer » réglés : un à-faire dont le titre porte la somme (« Taxe foncière 2026 :
/// 1 234,56 € ») est coché quand un prélèvement de cette somme exacte apparaît dans les relevés
/// autour de sa date limite. Seule la somme et la date servent ; rien du libellé n'est lu.
library;

import 'euro_amount.dart';
import 'papers.dart';
import 'statement.dart';

/// Jours avant la date limite où un paiement compte.
const settleDaysBefore = 60;

/// Jours après la date limite où un paiement compte.
const settleDaysAfter = 30;

final _amountInTitle = RegExp(r'(\d[\d ]*,\d{2})\s*€');

/// Les identifiants des à-faire « payer » ouverts, datés et chiffrés, dont un débit de même somme
/// figure dans [pLines] entre [settleDaysBefore] jours avant et [settleDaysAfter] jours après la date
/// limite.
List<String> paidTodoIds(List<PaperTodo> pTodos, List<StatementLine> pLines) => [
  for (final vTodo in pTodos)
    if (!vTodo.done && vTodo.kind == TodoKind.pay && _isPaid(vTodo, pLines)) vTodo.id,
];

bool _isPaid(PaperTodo pTodo, List<StatementLine> pLines) {
  final vDue = pTodo.due;
  final vText = _amountInTitle.firstMatch(pTodo.title)?.group(1);
  final vCents = vText == null ? null : parseEuroCents(vText);
  if (vDue == null || vCents == null) {
    return false;
  }
  final vFrom = vDue.subtract(const Duration(days: settleDaysBefore));
  final vTo = vDue.add(const Duration(days: settleDaysAfter + 1));

  return pLines.any(
    (pLine) =>
        pLine.cents < 0 &&
        -pLine.cents == vCents &&
        !pLine.date.isBefore(vFrom) &&
        pLine.date.isBefore(vTo),
  );
}
