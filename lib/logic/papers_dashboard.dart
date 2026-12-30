/// Tableau de bord des papiers : quatre compteurs à feux (papiers manquants, à-faire ouverts,
/// factures à vérifier, chèques énergie à suivre), vert à zéro, orange au-delà.
library;

import 'energy_cheque.dart';
import 'papers.dart';

/// Les quatre compteurs.
class DashboardCounts {
  const DashboardCounts({
    required this.missing,
    required this.todos,
    required this.billsToCheck,
    required this.chequesOpen,
  });

  final int missing;
  final int todos;
  final int billsToCheck;
  final int chequesOpen;

  /// Vrai quand rien n'est à faire.
  bool get allGood => missing + todos + billsToCheck + chequesOpen == 0;
}

/// Compte ce qui demande un geste dans [pPapers] (les papiers des dossiers montrés). [pMissing] et
/// [pTodos] viennent des dossiers ; les factures à vérifier et les chèques viennent du carnet.
DashboardCounts dashboardCounts({
  required List<Paper> pPapers,
  required ChequeBook pBook,
  required int pMissing,
  required int pTodos,
}) {
  final vBills = pPapers.where((pOne) => pBook.checks[pOne.id] == false).length;
  var vCheques = 0;
  for (final vPaper in pPapers) {
    final vAmount = pBook.amounts[vPaper.id];
    if (vPaper.kind != PaperKind.energyCheque || vAmount == null) {
      continue;
    }
    final vLight = chequeStatus(
      pPaperId: vPaper.id,
      pYear: vPaper.period.year,
      pAmountCents: vAmount,
      pBook: pBook,
    ).light;
    if (vLight == ChequeLight.notSent ||
        vLight == ChequeLight.waiting ||
        vLight == ChequeLight.partial) {
      vCheques++;
    }
  }

  return DashboardCounts(
    missing: pMissing,
    todos: pTodos,
    billsToCheck: vBills,
    chequesOpen: vCheques,
  );
}
