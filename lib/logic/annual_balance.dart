/// Bilan d'une année d'après les relevés : entrées, sorties et épargne des mois lus, face aux mêmes
/// mois de l'année d'avant. Les virements entre comptes et l'épargne ne comptent pas comme sorties.
library;

import 'cash_flow.dart';
import 'statement.dart';
import 'statement_categories.dart';

/// Nombre de mois lus minimal d'une année pour en faire le bilan.
const annualBalanceMinMonths = 3;

class AnnualBalance {
  const AnnualBalance({
    required this.year,
    required this.months,
    required this.incomeCents,
    required this.spentCents,
    required this.savedCents,
    this.previousSpentCents,
    this.previousIncomeCents,
  });

  final int year;

  /// Mois lus de l'année.
  final int months;
  final int incomeCents;
  final int spentCents;
  final int savedCents;

  /// Sorties et entrées des mêmes mois de l'année d'avant ; null quand elle n'est pas lue pour
  /// tous ces mois.
  final int? previousSpentCents;
  final int? previousIncomeCents;

  /// Ce qui reste : entrées moins sorties.
  int get leftCents => incomeCents - spentCents;

  /// Écart des sorties avec l'an passé, en pourcentage arrondi ; null sans comparaison.
  int? get spentChangePercent {
    final vBefore = previousSpentCents;
    if (vBefore == null || vBefore <= 0) {
      return null;
    }

    return ((spentCents - vBefore) * 100 / vBefore).round();
  }
}

/// Le bilan de la dernière année lue dans [pLines] ; null quand elle compte moins de
/// [annualBalanceMinMonths] mois.
AnnualBalance? annualBalance(
  Iterable<StatementLine> pLines, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  final vFlow = cashFlow(pLines, pMonths: 1200, pOverrides: pOverrides);
  if (vFlow.isEmpty) {
    return null;
  }
  final vYear = vFlow.last.month.year;
  final vThis = vFlow.where((pMonth) => pMonth.month.year == vYear).toList();
  if (vThis.length < annualBalanceMinMonths) {
    return null;
  }
  final vBeforeByMonth = {
    for (final vMonth in vFlow.where((pMonth) => pMonth.month.year == vYear - 1))
      vMonth.month.month: vMonth,
  };
  final vComparable = vThis.every((pMonth) => vBeforeByMonth.containsKey(pMonth.month.month));
  int sum(Iterable<CashFlowMonth> pMonths, int Function(CashFlowMonth) pPick) =>
      pMonths.fold(0, (pTotal, pMonth) => pTotal + pPick(pMonth));
  final vBefore = vComparable
      ? [for (final vMonth in vThis) vBeforeByMonth[vMonth.month.month]!]
      : const <CashFlowMonth>[];

  return AnnualBalance(
    year: vYear,
    months: vThis.length,
    incomeCents: sum(vThis, (pMonth) => pMonth.incomeCents),
    spentCents: sum(vThis, (pMonth) => pMonth.spentCents),
    savedCents: sum(vThis, (pMonth) => pMonth.savedCents),
    previousSpentCents: vComparable ? sum(vBefore, (pMonth) => pMonth.spentCents) : null,
    previousIncomeCents: vComparable ? sum(vBefore, (pMonth) => pMonth.incomeCents) : null,
  );
}
