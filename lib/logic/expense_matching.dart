/// Dépenses de logement retrouvées sur un relevé de compte : taxe foncière, assurance du
/// propriétaire, syndic et frais d'agence. Une proposition à valider, jamais appliquée seule ; sans
/// logement ou avec plusieurs, rien n'est proposé (le logement ne se devine pas).
library;

import 'rental.dart';
import 'statement.dart';

/// Une dépense proposée : la ligne du relevé et la nature qu'elle laisse penser.
class ExpenseMatch {
  const ExpenseMatch({required this.unitId, required this.kind, required this.line});

  final String unitId;
  final RentalExpenseKind kind;
  final StatementLine line;

  /// Identifiant stable : la même ligne proposée deux fois donne la même dépense.
  String get id => 'rel-${line.date.millisecondsSinceEpoch}-${line.cents.abs()}-${kind.name}';

  RentalExpense get expense => RentalExpense(
    id: id,
    unitId: unitId,
    kind: kind,
    amountCents: line.cents.abs(),
    paidOn: line.date,
    label: line.label,
  );
}

const _rules = <(RentalExpenseKind, List<String>)>[
  (RentalExpenseKind.propertyTax, ['taxe fonciere', 'tresor public taxe fonciere']),
  (RentalExpenseKind.insurance, ['assurance pno', 'assurance proprietaire', 'pno']),
  (RentalExpenseKind.coproProvision, ['syndic', 'appel de fonds', 'charges copropriete']),
  (RentalExpenseKind.management, ['agence', 'honoraires gestion', 'frais de gestion']),
];

/// Nature d'un libellé de relevé, ou nul quand rien ne la désigne.
RentalExpenseKind? expenseKindOfLabel(String pLabel) {
  final vText = ' ${normalizeLabel(pLabel)} ';
  for (final (vKind, vWords) in _rules) {
    if (vWords.any((pWord) => vText.contains(' $pWord '))) {
      return vKind;
    }
  }

  return null;
}

/// Les dépenses de [pData] retrouvées dans [pLines] : une sortie d'argent dont le libellé désigne
/// une nature, pas déjà notée (même jour, même montant, même nature). Vide sauf avec un seul
/// logement.
List<ExpenseMatch> matchRentalExpenses(List<StatementLine> pLines, RentalData pData) {
  if (pData.units.length != 1) {
    return const [];
  }
  final vUnit = pData.units.first.id;
  final rMatches = <ExpenseMatch>[];
  for (final vLine in pLines) {
    if (vLine.cents >= 0) {
      continue;
    }
    final vKind = expenseKindOfLabel(vLine.label);
    if (vKind == null) {
      continue;
    }
    final vMatch = ExpenseMatch(unitId: vUnit, kind: vKind, line: vLine);
    final vKnown = pData.expenses.any(
      (pExpense) =>
          pExpense.id == vMatch.id ||
          (pExpense.unitId == vUnit &&
              pExpense.kind == vKind &&
              pExpense.amountCents == vLine.cents.abs() &&
              pExpense.paidOn == vLine.date),
    );
    if (!vKnown && rMatches.every((pOther) => pOther.id != vMatch.id)) {
      rMatches.add(vMatch);
    }
  }

  return rMatches;
}
