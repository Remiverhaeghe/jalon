/// Documents tirés des relevés : le bilan d'une année, le repérage des dépenses déclarables aux
/// impôts et le dossier de prêt (revenus et charges moyens, sans libellés).
library;

import 'cash_flow.dart';
import 'statement.dart';
import 'statement_categories.dart';
import 'statement_recurring.dart';
import 'tax_receipts.dart';

/// Bilan d'une année civile.
class YearReport {
  const YearReport({
    required this.year,
    required this.months,
    required this.incomeCents,
    required this.spentCents,
    required this.savedCents,
    required this.families,
    required this.recurringYearlyCents,
    required this.recurringCount,
  });

  final int year;

  /// Nombre de mois de l'année couverts par les relevés.
  final int months;
  final int incomeCents;
  final int spentCents;
  final int savedCents;

  /// Les familles de dépenses les plus lourdes, de la plus grosse à la plus petite.
  final List<(StatementCategory, int)> families;

  /// Ce que les paiements qui reviennent coûtent par an, et combien il y en a.
  final int recurringYearlyCents;
  final int recurringCount;

  int get leftCents => incomeCents - spentCents;
}

/// Familles qui ne sont pas des dépenses : elles n'entrent pas dans le classement.
const _notSpending = {
  StatementCategory.savings,
  StatementCategory.transfer,
  StatementCategory.income,
};

/// Le bilan de [pYear] d'après [pLines] (déjà sans les virements entre comptes), les [pTop] plus
/// grosses familles. Null quand aucune ligne ne tombe dans l'année.
YearReport? yearReport(
  List<StatementLine> pLines,
  int pYear, {
  Map<String, StatementCategory> pOverrides = const {},
  int pTop = 6,
}) {
  final vYear = [
    for (final vLine in pLines)
      if (vLine.date.year == pYear) vLine,
  ];
  if (vYear.isEmpty) {
    return null;
  }
  final vFlow = cashFlow(vYear, pMonths: 12, pOverrides: pOverrides);
  final vSpent =
      spendingByCategory(
          vYear,
          pOverrides: pOverrides,
        ).entries.where((pEntry) => !_notSpending.contains(pEntry.key)).toList()
        ..sort((pA, pB) => pB.value.compareTo(pA.value));
  final vRecurring = detectSubscriptions(pLines, pOverrides: pOverrides);

  return YearReport(
    year: pYear,
    months: vFlow.length,
    incomeCents: vFlow.fold(0, (pSum, pRow) => pSum + pRow.incomeCents),
    spentCents: vFlow.fold(0, (pSum, pRow) => pSum + pRow.spentCents),
    savedCents: vFlow.fold(0, (pSum, pRow) => pSum + pRow.savedCents),
    families: [for (final vEntry in vSpent.take(pTop)) (vEntry.key, vEntry.value)],
    recurringYearlyCents: subscriptionsYearlyCents(vRecurring),
    recurringCount: vRecurring.length,
  );
}

/// Dossier de prêt : des moyennes mensuelles, sans aucun libellé d'opération.
class LoanFile {
  const LoanFile({
    required this.months,
    required this.incomeCents,
    required this.spentCents,
    required this.fixedCents,
    required this.savedCents,
  });

  /// Nombre de mois moyennés.
  final int months;

  /// Revenus, dépenses, charges fixes (paiements qui reviennent) et épargne, par mois en moyenne.
  final int incomeCents;
  final int spentCents;
  final int fixedCents;
  final int savedCents;

  /// Part des revenus prise par les charges fixes, en pourcentage ; null sans revenu.
  int? get fixedPercent => incomeCents > 0 ? (fixedCents * 100 / incomeCents).round() : null;
}

/// Moyennes des [pMonths] derniers mois lus ; null sans mois.
LoanFile? loanFile(
  List<StatementLine> pLines, {
  Map<String, StatementCategory> pOverrides = const {},
  int pMonths = 6,
}) {
  final vFlow = cashFlow(pLines, pMonths: pMonths, pOverrides: pOverrides);
  if (vFlow.isEmpty) {
    return null;
  }
  int average(int Function(CashFlowMonth) pValue) =>
      (vFlow.fold(0, (pSum, pRow) => pSum + pValue(pRow)) / vFlow.length).round();
  final vFixed = subscriptionsYearlyCents(detectSubscriptions(pLines, pOverrides: pOverrides));

  return LoanFile(
    months: vFlow.length,
    incomeCents: average((pRow) => pRow.incomeCents),
    spentCents: average((pRow) => pRow.spentCents),
    fixedCents: (vFixed / 12).round(),
    savedCents: average((pRow) => pRow.savedCents),
  );
}

/// Une opération qui pourrait donner droit à une réduction ou à un crédit d'impôt.
class TaxCandidate {
  const TaxCandidate({required this.kind, required this.line});

  final ReceiptKind kind;
  final StatementLine line;
}

const _taxWords = <ReceiptKind, List<String>>{
  ReceiptKind.donation: [
    'don',
    'dons',
    'croix rouge',
    'restos du coeur',
    'unicef',
    'fondation',
    'telethon',
    'secours populaire',
    'secours catholique',
  ],
  ReceiptKind.homeHelp: ['cesu', 'urssaf cesu', 'service a la personne', 'menage'],
  ReceiptKind.childcare: [
    'creche',
    'nounou',
    'assistante maternelle',
    'pajemploi',
    'halte garderie',
  ],
};

/// Les dépenses de [pYear] dont le libellé évoque un don, un emploi à domicile ou une garde
/// d'enfant, du plus ancien au plus récent. Ce sont des pistes à confirmer avec les justificatifs,
/// pas des reçus.
List<TaxCandidate> taxCandidates(Iterable<StatementLine> pLines, int pYear) {
  final rFound = <TaxCandidate>[];
  for (final vLine in pLines) {
    if (vLine.cents >= 0 || vLine.date.year != pYear) {
      continue;
    }
    final vText = ' ${normalizeLabel(vLine.label)} ';
    for (final vEntry in _taxWords.entries) {
      if (vEntry.value.any((pWord) => vText.contains(' $pWord '))) {
        rFound.add(TaxCandidate(kind: vEntry.key, line: vLine));
        break;
      }
    }
  }
  rFound.sort((pA, pB) => pA.line.date.compareTo(pB.line.date));

  return rFound;
}

/// Total des [pCandidates] d'une [pKind], en centimes positifs.
int taxTotalCents(Iterable<TaxCandidate> pCandidates, ReceiptKind pKind) =>
    pCandidates.where((pOne) => pOne.kind == pKind).fold(0, (pSum, pOne) => pSum - pOne.line.cents);
