import 'dart:convert';

import '../logic/activity_log.dart';
import '../logic/paper_envelope.dart';
import '../logic/pc_bridge.dart';
import '../logic/recovery_crypto.dart';
import '../net/pc_link.dart';
import '../storage/pc_bridge_store.dart';
import '../storage/proof_store.dart';
import '../storage/weekly_send_store.dart';

/// Ce qu'a donné l'envoi d'un papier au PC.
enum PaperSendResult { sent, noKey, noBridge, missing, failed }

/// Envoie le fichier d'un papier au PC, chiffré pour la clé de récupération de l'envoi
/// hebdomadaire : il ne part jamais en clair, et rien ne part sans cette clé. Le nom du fichier
/// déposé ne dit rien du papier ; le nom et les sous-dossiers dits dans l'enveloppe, eux, le disent.
Future<PaperSendResult> sendPaperToPc({
  required String pProofName,
  required ProofStore pProofs,
  required WeeklySendStore pWeekly,
  required PcBridgeStore pBridgeStore,
  required PcLink pLink,
  required DateTime pNow,
  String pTopic = 'papier',
  String? pFileName,
  List<String> pFolders = const [],
}) async {
  final vSend = await pWeekly.load();
  if (!vSend.isReady) {
    return PaperSendResult.noKey;
  }
  final vBridge = await pBridgeStore.load();
  if (!vBridge.isValid) {
    return PaperSendResult.noBridge;
  }
  final vBytes = await pProofs.read(pProofName);
  if (vBytes == null) {
    return PaperSendResult.missing;
  }
  try {
    final vSealed = await encryptForRecovery(
      paperEnvelopeJson(pFileName ?? pProofName, vBytes, pFolders: pFolders),
      vSend.publicKey,
    );
    await pLink.send(vBridge, bridgeFileName(pTopic, 'json', pNow), utf8.encode(vSealed));
  } on Object catch (pError) {
    noteActivity(
      'papiers',
      'Envoi d\'un papier impossible : ${pError.runtimeType}',
      pLevel: LogLevel.error,
    );

    return PaperSendResult.failed;
  }
  noteActivity('papiers', 'Papier envoyé au PC, chiffré');

  return PaperSendResult.sent;
}
