import '../logic/activity_log.dart';
import '../logic/duplicate_papers.dart';
import '../storage/paper_store.dart';
import 'papers_controller.dart';

/// Les papiers à fichier, avec l'empreinte et le poids de leur fichier (un fichier illisible est
/// laissé de côté). Un fichier partagé n'est lu qu'une fois.
Future<List<DigestedPaper>> digestedPapers(PapersController pPapers) async {
  final vProofs = pPapers.proofs;
  final rList = <DigestedPaper>[];
  if (vProofs == null) {
    return rList;
  }
  final vSeen = <String, (String, int)?>{};
  for (final vPaper in pPapers.data.papers) {
    final vName = vPaper.proof;
    if (vName == null) {
      continue;
    }
    if (!vSeen.containsKey(vName)) {
      final vDigest = await vProofs.digest(vName);
      final vBytes = await vProofs.sizeOf(vName);
      vSeen[vName] = vDigest == null || vBytes == null ? null : (vDigest, vBytes);
    }
    if (vSeen[vName] case (final String vDigest, final int vBytes)) {
      rList.add(DigestedPaper(vPaper, vDigest, vBytes));
    }
  }

  return rList;
}

/// Fusionne les doublons de [pGroups] : chaque papier en trop reprend le fichier gardé, puis son
/// ancien fichier est effacé quand plus aucun papier ne le garde. Rend les octets gagnés.
Future<int> mergeDuplicates(PapersController pPapers, List<DuplicateGroup> pGroups) async {
  final vNewProof = <String, String>{};
  final vOld = <String>{};
  var rSaved = 0;
  for (final vGroup in pGroups) {
    final vKept = vGroup.keep.paper.proof;
    if (vKept == null) {
      continue;
    }
    rSaved += vGroup.savedBytes;
    for (final vExtra in vGroup.extras) {
      vNewProof[vExtra.paper.id] = vKept;
      if (vExtra.paper.proof case final String vName) {
        vOld.add(vName);
      }
    }
  }
  if (vNewProof.isEmpty) {
    return 0;
  }
  final vData = pPapers.data;
  await pPapers.replaceAll(
    PaperData(
      folders: vData.folders,
      identities: vData.identities,
      rules: vData.rules,
      papers: [
        for (final vPaper in vData.papers)
          if (vNewProof[vPaper.id] case final String vProof) vPaper.withProof(vProof) else vPaper,
      ],
      todos: vData.todos,
    ),
  );
  for (final vName in vOld) {
    if (!pPapers.data.papers.any((pPaper) => pPaper.proof == vName)) {
      await pPapers.proofs?.remove(vName);
    }
  }
  noteActivity('photos', 'doublons fusionnés : ${vNewProof.length} papiers, $rSaved octets');

  return rSaved;
}
