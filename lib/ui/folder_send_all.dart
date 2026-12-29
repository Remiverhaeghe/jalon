import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/papers.dart';
import '../net/pc_link.dart';
import '../state/paper_send.dart';
import '../state/papers_controller.dart';
import '../storage/pc_bridge_store.dart';
import '../storage/weekly_send_store.dart';
import 'paper_category_text.dart';

/// Envoie au PC, chiffrés, tous les papiers d'un dossier qui ont un fichier. Chaque papier part
/// dans son fichier `jalon-papier-N-…json` ; l'envoi s'arrête au premier refus et le dit.
Future<void> sendFolderToPc(
  BuildContext pContext, {
  required PapersController pPapers,
  required String pFolderId,
  required PcBridgeStore pBridge,
  required WeeklySendStore pWeekly,
  required PcLink pLink,
}) async {
  final vTexts = AppLocalizations.of(pContext);
  final vMessenger = ScaffoldMessenger.of(pContext);
  final vProofs = pPapers.proofs;
  final vSent0 = [
    for (final Paper vPaper in pPapers.data.papers)
      if (vPaper.folderId == pFolderId && vPaper.proof != null) vPaper,
  ];
  final vNames = [for (final vPaper in vSent0) vPaper.proof!];
  if (vProofs == null || vNames.isEmpty) {
    vMessenger.showSnackBar(SnackBar(content: Text(vTexts.papersSendFolderNone)));

    return;
  }
  var vSent = 0;
  PaperSendResult? vStop;
  for (var vAt = 0; vAt < vNames.length; vAt++) {
    final vResult = await sendPaperToPc(
      pProofName: vNames[vAt],
      pFileName: paperFileName(vTexts, vSent0[vAt]),
      pFolders: paperFolders(vTexts, vSent0[vAt]),
      pProofs: vProofs,
      pWeekly: pWeekly,
      pBridgeStore: pBridge,
      pLink: pLink,
      pNow: pPapers.now,
      pTopic: 'papier-${vAt + 1}',
    );
    if (vResult == PaperSendResult.sent) {
      vSent++;
    } else if (vResult != PaperSendResult.missing) {
      vStop = vResult;
      break;
    }
  }
  vMessenger.showSnackBar(
    SnackBar(
      content: Text(switch (vStop) {
        null => vTexts.papersSentManyPc(vSent),
        PaperSendResult.noKey => vTexts.papersSendNoKey,
        _ => vTexts.papersSendFailed,
      }),
    ),
  );
}
