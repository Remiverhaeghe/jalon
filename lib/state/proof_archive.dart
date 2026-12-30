import 'dart:typed_data';

import '../logic/activity_log.dart';
import '../logic/papers.dart';
import 'papers_controller.dart';

/// Range [pBytes] (un PDF réuni) chez l'appli comme papier « autre » de [pYear] dans le dossier
/// [pFolderId] : le fichier part chiffré avec les autres pièces. Rend l'identifiant du papier, ou
/// null sans réserve de fichiers.
Future<String?> archiveMergedPdf({
  required PapersController pPapers,
  required String pFolderId,
  required Uint8List pBytes,
  required int pYear,
  required DateTime pNow,
}) async {
  final vProofs = pPapers.proofs;
  if (vProofs == null) {
    return null;
  }
  final vId = pPapers.newId();
  final vName = '$vId-${pNow.millisecondsSinceEpoch}.pdf';
  await vProofs.put(vName, pBytes);
  await pPapers.addPapers([
    Paper(
      id: vId,
      folderId: pFolderId,
      kind: PaperKind.other,
      period: DateTime(pYear),
      proof: vName,
    ),
  ]);
  noteActivity('export', 'PDF réuni rangé en archive de l\'année');

  return vId;
}
