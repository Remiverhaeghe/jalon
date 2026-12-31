import '../logic/activity_log.dart';
import '../logic/papers.dart';
import '../net/pc_link.dart';
import '../storage/paper_store.dart';
import '../storage/pc_bridge_store.dart';
import '../storage/proof_store.dart';
import '../storage/weekly_send_store.dart';
import 'paper_send.dart';
import 'papers_controller.dart';

/// Archive un papier au PC : son fichier part chiffré (jamais en clair), puis il est effacé du
/// téléphone. La fiche, le texte lu et les chiffres restent. Rien n'est effacé tant que le PC n'a
/// pas accepté le fichier. Rend le résultat de l'envoi.
Future<PaperSendResult> offloadPaper({
  required PapersController pPapers,
  required Paper pPaper,
  required String pFileName,
  required List<String> pFolders,
  required WeeklySendStore pWeekly,
  required PcBridgeStore pBridge,
  required PcLink pLink,
}) async {
  final vName = pPaper.proof;
  final vProofs = pPapers.proofs;
  if (vName == null || vProofs == null) {
    return PaperSendResult.missing;
  }
  final vResult = await sendPaperToPc(
    pProofName: vName,
    pFileName: pFileName,
    pFolders: pFolders,
    pProofs: vProofs,
    pWeekly: pWeekly,
    pBridgeStore: pBridge,
    pLink: pLink,
    pNow: pPapers.now,
    pTopic: 'archive',
  );
  if (vResult != PaperSendResult.sent) {
    return vResult;
  }
  await _replace(pPapers, pPaper.id, (pOne) => pOne.withOffloaded(pOffloaded: true));
  if (!pPapers.data.papers.any((pOne) => pOne.proof == vName)) {
    await vProofs.remove(vName);
  }
  noteActivity('papiers', 'Papier archivé au PC, fichier libéré du téléphone');

  return vResult;
}

/// Remet sur le téléphone le fichier d'un papier archivé : l'utilisateur choisit le fichier que le
/// script du PC a déchiffré. Rend vrai quand un fichier est remis ; faux quand on renonce.
Future<bool> restorePaper(PapersController pPapers, Paper pPaper) async {
  final vProofs = pPapers.proofs;
  if (vProofs == null || !pPaper.offloaded) {
    return false;
  }
  final vName = await vProofs.add(pPaper.id, ProofSource.pdf);
  if (vName == null) {
    return false;
  }
  await _replace(
    pPapers,
    pPaper.id,
    (pOne) => pOne.withOffloaded(pOffloaded: false, pProof: vName),
  );
  noteActivity('papiers', 'Fichier d\'un papier archivé remis sur le téléphone');

  return true;
}

Future<void> _replace(
  PapersController pPapers,
  String pPaperId,
  Paper Function(Paper) pChange,
) {
  final vData = pPapers.data;

  return pPapers.replaceAll(
    PaperData(
      folders: vData.folders,
      identities: vData.identities,
      rules: vData.rules,
      papers: [
        for (final vPaper in vData.papers)
          if (vPaper.id == pPaperId) pChange(vPaper) else vPaper,
      ],
      todos: vData.todos,
    ),
  );
}
