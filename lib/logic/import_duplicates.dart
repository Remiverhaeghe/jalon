/// Repère, dans un lot de papiers à ranger, ceux qui existent déjà dans leur dossier (même sorte,
/// même période) ou qui reviennent deux fois dans le lot : ils sont décochés d'office, rien ne
/// disparaît sans que la personne le décide. Les papiers « autre » ne se comparent pas : leur période
/// ne dit rien. Deux relevés de comptes différents le même mois ne sont pas des doublons.
library;

import 'papers.dart';

bool _same(Paper pA, Paper pB) =>
    pA.folderId == pB.folderId &&
    pA.kind == pB.kind &&
    pA.kind != PaperKind.other &&
    pA.period == pB.period &&
    (pA.account == null || pB.account == null || pA.account == pB.account) &&
    (pA.bank == null || pB.bank == null || pA.bank == pB.bank);

/// Rangs des [pCandidates] (null : sans dossier, ignoré) qui doublent un papier de [pExisting] ou un
/// candidat plus haut dans la liste.
Set<int> duplicateIndexes(List<Paper?> pCandidates, List<Paper> pExisting) {
  final rDuplicates = <int>{};
  for (var vAt = 0; vAt < pCandidates.length; vAt++) {
    final vPaper = pCandidates[vAt];
    if (vPaper == null) {
      continue;
    }
    final vSeen = pExisting.any((pOther) => _same(vPaper, pOther));
    final vEarlier = [
      for (var vBefore = 0; vBefore < vAt; vBefore++)
        if (pCandidates[vBefore] != null && !rDuplicates.contains(vBefore)) pCandidates[vBefore]!,
    ].any((pOther) => _same(vPaper, pOther));
    if (vSeen || vEarlier) {
      rDuplicates.add(vAt);
    }
  }

  return rDuplicates;
}
