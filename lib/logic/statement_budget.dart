import 'statement.dart';
import 'statement_categories.dart';
import 'statement_review.dart';

/// Pas d'arrondi des plafonds proposés : 5 €.
const budgetStepCents = 500;

/// Dépense mensuelle moyenne sous laquelle une famille n'a pas besoin de plafond : 5 €.
const _minimumMonthlyCents = 500;

/// Plafonds mensuels proposés d'après les relevés : la dépense moyenne par mois de chaque famille,
/// arrondie aux 5 € au-dessus. Les revenus, l'épargne, le logement et les dépenses sans famille
/// n'ont pas de plafond proposé.
Map<StatementCategory, int> suggestBudgets(
  Iterable<StatementLine> pLines, {
  Map<String, StatementCategory> pOverrides = const {},
}) {
  final vLines = pLines.toList();
  final vMonths = {for (final vLine in vLines) monthOf(vLine.date)}.length;
  if (vMonths == 0) {
    return const {};
  }
  final vSpent = spendingByCategory(vLines, pOverrides: pOverrides);
  final rLimits = <StatementCategory, int>{};
  for (final vEntry in vSpent.entries) {
    if (vEntry.key == StatementCategory.income ||
        vEntry.key == StatementCategory.savings ||
        vEntry.key == StatementCategory.housing ||
        vEntry.key == StatementCategory.other) {
      continue;
    }
    final vAverage = vEntry.value / vMonths;
    if (vAverage < _minimumMonthlyCents) {
      continue;
    }
    rLimits[vEntry.key] = (vAverage / budgetStepCents).ceil() * budgetStepCents;
  }

  return rLimits;
}
