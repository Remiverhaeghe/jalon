/// Flux d'argent mois par mois : ce qui est entré, sorti et mis de côté, sur les derniers mois lus.
library;

import 'statement.dart';
import 'statement_categories.dart';
import 'statement_money.dart';
import 'statement_review.dart';

/// Un mois du flux : entrées, sorties (épargne et virements internes exclus) et épargne nette.
class CashFlowMonth {
  const CashFlowMonth({
    required this.month,
    required this.incomeCents,
    required this.spentCents,
    required this.savedCents,
  });

  final DateTime month;
  final int incomeCents;
  final int spentCents;

  /// Épargne nette du mois : versements moins reprises.
  final int savedCents;

  int get leftCents => incomeCents - spentCents;

  /// Part des entrées mise de côté ; null sans entrée.
  int? get savedPercent => incomeCents > 0 ? (savedCents * 100 / incomeCents).round() : null;
}

/// Les [pMonths] derniers mois de [pLines], du plus ancien au plus récent. Les lignes sont celles
/// de l'analyse, déjà sans les virements entre comptes.
List<CashFlowMonth> cashFlow(
  Iterable<StatementLine> pLines, {
  int pMonths = 12,
  Map<String, StatementCategory> pOverrides = const {},
}) {
  final vRows = monthlyTable(pLines, pOverrides: pOverrides);
  final vSaved = <DateTime, int>{};
  for (final vLine in pLines) {
    if (categorize(vLine.label, vLine.cents, pOverrides: pOverrides) == StatementCategory.savings) {
      final vMonth = monthOf(vLine.date);
      vSaved[vMonth] = (vSaved[vMonth] ?? 0) - vLine.cents;
    }
  }
  final vLast = vRows.length > pMonths ? vRows.sublist(vRows.length - pMonths) : vRows;

  return [
    for (final vRow in vLast)
      CashFlowMonth(
        month: vRow.month,
        incomeCents: vRow.incomeCents,
        spentCents: vRow.spentCents,
        savedCents: vSaved[vRow.month] ?? 0,
      ),
  ];
}

/// Épargne nette moyenne par mois sur les [pMonths] derniers mois de [pFlow] ; 0 sans mois.
int averageSavedCents(List<CashFlowMonth> pFlow, {int pMonths = 6}) {
  final vLast = pFlow.length > pMonths ? pFlow.sublist(pFlow.length - pMonths) : pFlow;
  if (vLast.isEmpty) {
    return 0;
  }

  return (vLast.fold(0, (pSum, pRow) => pSum + pRow.savedCents) / vLast.length).round();
}
