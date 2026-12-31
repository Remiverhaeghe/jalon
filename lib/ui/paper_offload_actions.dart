import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../net/pc_link.dart';
import '../logic/papers.dart';
import '../state/paper_offload.dart';
import '../state/paper_send.dart';
import '../state/papers_controller.dart';
import '../storage/pc_bridge_store.dart';
import '../storage/weekly_send_store.dart';
import 'paper_category_text.dart';

/// Archive le papier au PC (fichier chiffré, puis libéré du téléphone) et dit ce qui s'est passé.
Future<void> offloadPaperWithMessage(
  BuildContext pContext, {
  required PapersController pPapers,
  required Paper pPaper,
  required WeeklySendStore pWeekly,
  required PcBridgeStore pBridge,
  required PcLink pLink,
}) async {
  final vTexts = AppLocalizations.of(pContext);
  final vMessenger = ScaffoldMessenger.of(pContext);
  final vResult = await offloadPaper(
    pPapers: pPapers,
    pPaper: pPaper,
    pFileName: paperFileName(vTexts, pPaper),
    pFolders: paperFolders(vTexts, pPaper),
    pWeekly: pWeekly,
    pBridge: pBridge,
    pLink: pLink,
  );
  vMessenger.showSnackBar(
    SnackBar(
      content: Text(switch (vResult) {
        PaperSendResult.sent => vTexts.papersOffloadDone,
        PaperSendResult.noKey => vTexts.papersSendNoKey,
        PaperSendResult.missing => vTexts.proofMissing,
        PaperSendResult.noBridge || PaperSendResult.failed => vTexts.papersSendFailed,
      }),
    ),
  );
}
