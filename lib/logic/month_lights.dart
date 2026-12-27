/// Un feu par mois lu : vert quand au moins 10 % des entrées restent, orange quand il reste moins,
/// rouge quand les sorties dépassent les entrées. Sans entrée, pas de feu.
library;

import 'cash_flow.dart';

enum MonthLight { good, watch, bad }

/// Part des entrées qui doit rester pour un mois vert : 10 %.
const monthGoodPercent = 10;

MonthLight? monthLight(CashFlowMonth pMonth) {
  if (pMonth.incomeCents <= 0) {
    return null;
  }
  if (pMonth.leftCents < 0) {
    return MonthLight.bad;
  }

  return pMonth.leftCents * 100 >= pMonth.incomeCents * monthGoodPercent
      ? MonthLight.good
      : MonthLight.watch;
}
