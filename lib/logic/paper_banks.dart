/// Rangement des relevés de compte d'un dossier par banque : un groupe par banque, les mois les plus
/// récents d'abord, et les autres papiers à part.
library;

import 'papers.dart';
import 'statement_bank.dart';

/// Un groupe de papiers : les relevés d'une banque, ou les autres papiers quand [bank] est nul.
class PaperGroup {
  const PaperGroup({required this.bank, required this.papers});

  final StatementBank? bank;
  final List<Paper> papers;
}

/// Répartit [pPapers] : d'abord les papiers qui ne sont pas des relevés (dans l'ordre reçu), puis un
/// groupe par banque dans l'ordre des banques connues, « banque non reconnue » en dernier. Un
/// groupe vide n'existe pas.
List<PaperGroup> groupPapersByBank(List<Paper> pPapers) {
  final vOthers = [
    for (final vPaper in pPapers)
      if (vPaper.kind != PaperKind.bankStatement) vPaper,
  ];
  final vByBank = <StatementBank, List<Paper>>{};
  for (final vPaper in pPapers) {
    if (vPaper.kind == PaperKind.bankStatement) {
      final vBank = StatementBank.fromId(vPaper.bank) ?? StatementBank.unknown;
      vByBank.putIfAbsent(vBank, () => []).add(vPaper);
    }
  }

  return [
    if (vOthers.isNotEmpty) PaperGroup(bank: null, papers: vOthers),
    for (final vBank in StatementBank.values)
      if (vByBank[vBank] case final List<Paper> vList)
        PaperGroup(
          bank: vBank,
          papers: [...vList]..sort((pA, pB) => pB.period.compareTo(pA.period)),
        ),
  ];
}
