/// Rangement des relevés de compte d'un dossier par banque : un groupe par banque, les mois les plus
/// récents d'abord, et les autres papiers à part.
library;

import 'papers.dart';
import 'statement_bank.dart';

/// Un groupe de papiers : les relevés d'une banque, ou les autres papiers quand [bank] est nul.
class PaperGroup {
  const PaperGroup({required this.bank, this.account = '', required this.papers});

  final StatementBank? bank;

  /// Nom du compte quand une banque en tient plusieurs ; vide sinon.
  final String account;
  final List<Paper> papers;
}

/// Répartit [pPapers] : d'abord les papiers qui ne sont pas des relevés (dans l'ordre reçu), puis un
/// groupe par banque et par compte dans l'ordre des banques connues, « banque non reconnue » en
/// dernier. Un groupe vide n'existe pas.
List<PaperGroup> groupPapersByBank(List<Paper> pPapers) {
  final vOthers = [
    for (final vPaper in pPapers)
      if (vPaper.kind != PaperKind.bankStatement) vPaper,
  ];
  final vByBank = <StatementBank, Map<String, List<Paper>>>{};
  for (final vPaper in pPapers) {
    if (vPaper.kind == PaperKind.bankStatement) {
      final vBank = StatementBank.fromId(vPaper.bank) ?? StatementBank.unknown;
      vByBank.putIfAbsent(vBank, () => {}).putIfAbsent(vPaper.account ?? '', () => []).add(vPaper);
    }
  }

  return [
    if (vOthers.isNotEmpty) PaperGroup(bank: null, papers: vOthers),
    for (final vBank in StatementBank.values)
      if (vByBank[vBank] case final Map<String, List<Paper>> vAccounts)
        for (final vAccount in (vAccounts.keys.toList()..sort()))
          PaperGroup(
            bank: vBank,
            account: vAccount,
            papers: [...vAccounts[vAccount]!]..sort((pA, pB) => pB.period.compareTo(pA.period)),
          ),
  ];
}

/// Mois sans relevé dans [pStatements] (ceux d'une même banque), du plus ancien au plus récent : tous
/// les mois entre le premier et le dernier relevé, et ceux qui ont suivi jusqu'au mois dernier
/// (le relevé d'un mois arrive le mois suivant). Vide sans relevé.
List<DateTime> missingStatementMonths(List<Paper> pStatements, DateTime pNow) {
  if (pStatements.isEmpty) {
    return const [];
  }
  final vHave = {for (final vPaper in pStatements) monthStart(vPaper.period)};
  final vSorted = vHave.toList()..sort();
  final vLastDone = DateTime(pNow.year, pNow.month - 1);
  final vEnd = vSorted.last.isAfter(vLastDone) ? vSorted.last : vLastDone;
  final rMissing = <DateTime>[];
  var vMonth = vSorted.first;
  while (!vMonth.isAfter(vEnd)) {
    if (!vHave.contains(vMonth)) {
      rMissing.add(vMonth);
    }
    vMonth = DateTime(vMonth.year, vMonth.month + 1);
  }

  return rMissing;
}

/// Identifiants des relevés qui se répètent dans [pStatements] : plusieurs relevés du même mois
/// pour une même banque, souvent le même fichier importé deux fois.
Set<String> duplicateStatementIds(List<Paper> pStatements) {
  final vSeen = <String, List<String>>{};
  for (final vPaper in pStatements) {
    final vKey = '${vPaper.bank ?? ''}|${vPaper.account ?? ''}|${monthStart(vPaper.period)}';
    vSeen.putIfAbsent(vKey, () => []).add(vPaper.id);
  }

  return {
    for (final vIds in vSeen.values)
      if (vIds.length > 1) ...vIds,
  };
}

/// Sortes de papier dont un seul exemplaire existe par période : un second est un doublon probable.
/// Les factures d'énergie, de téléphone et les quittances peuvent légitimement se répéter (plusieurs
/// logements ou lignes).
const _uniquePerPeriod = {
  PaperKind.payslip,
  PaperKind.taxNotice,
  PaperKind.insuranceCertificate,
  PaperKind.carInsurance,
  PaperKind.energyCheque,
};

/// Identifiants des papiers de [pPapers] (hors relevés) qui se répètent : même sorte, même période.
Set<String> duplicatePaperIds(List<Paper> pPapers) {
  final vSeen = <String, List<String>>{};
  for (final vPaper in pPapers) {
    if (_uniquePerPeriod.contains(vPaper.kind)) {
      vSeen.putIfAbsent('${vPaper.kind.name}|${vPaper.period}', () => []).add(vPaper.id);
    }
  }

  return {
    for (final vIds in vSeen.values)
      if (vIds.length > 1) ...vIds,
  };
}

/// Mois sans relevé d'un compte (banque reconnue seulement).
class MissingStatements {
  const MissingStatements({required this.bank, required this.account, required this.months});

  final StatementBank bank;
  final String account;
  final List<DateTime> months;
}

/// Pour chaque banque et compte reconnus de [pPapers], les mois de relevé qui manquent ; les
/// comptes complets et les relevés de banque inconnue sont ignorés.
List<MissingStatements> missingByAccount(List<Paper> pPapers, DateTime pNow) => [
  for (final vGroup in groupPapersByBank(pPapers))
    if (vGroup.bank != null && vGroup.bank != StatementBank.unknown)
      if (missingStatementMonths(vGroup.papers, pNow) case final vMonths when vMonths.isNotEmpty)
        MissingStatements(bank: vGroup.bank!, account: vGroup.account, months: vMonths),
];
