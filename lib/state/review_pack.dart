import 'dart:typed_data';

import '../logic/activity_log.dart';
import '../logic/income_proofs.dart';
import '../logic/papers.dart';
import '../logic/payslip_proofs.dart';
import '../storage/pdf_merge.dart';
import 'papers_controller.dart';
import 'proof_archive.dart';

/// Range dans le dossier « Entretien » de [pOwnerId] (créé s'il n'existe pas) la fiche d'entretien
/// [pSheet], les bulletins de [pYear] réunis en un PDF et les justificatifs de revenus réunis en un
/// PDF. Rend le nombre de pièces rangées ; 0 sans réserve de fichiers.
Future<int> fileReviewPack({
  required PapersController pPapers,
  required String pOwnerId,
  required int pYear,
  required String pFolderName,
  required Uint8List pSheet,
  required DateTime pNow,
}) async {
  final vProofs = pPapers.proofs;
  if (vProofs == null) {
    return 0;
  }
  final vOwnerPapers = [
    for (final vFolder in pPapers.folders)
      if (vFolder.ownerId == pOwnerId) ...pPapers.papersFor(vFolder.id),
  ];
  final vExisting = pPapers.folders
      .where((pFolder) => pFolder.ownerId == pOwnerId && pFolder.name == pFolderName)
      .firstOrNull;
  final vFolder = vExisting ?? await pPapers.addFolder(pFolderName, pOwnerId: pOwnerId);
  var rFiled = 0;
  Future<void> keep(Uint8List? pBytes) async {
    if (pBytes == null) {
      return;
    }
    final vId = await archiveMergedPdf(
      pPapers: pPapers,
      pFolderId: vFolder.id,
      pBytes: pBytes,
      pYear: pYear,
      pNow: pNow,
    );
    if (vId != null) {
      rFiled++;
    }
  }

  Future<Uint8List?> merged(List<Paper> pPapersToMerge) async => mergePdfs([
    for (final vPaper in pPapersToMerge)
      if (vPaper.proof != null)
        if (await vProofs.read(vPaper.proof!) case final Uint8List vBytes) vBytes,
  ]);

  await keep(pSheet);
  await keep(await merged(payslipProofsOfYear(vOwnerPapers, pYear)));
  await keep(await merged(incomeProofPapers(vOwnerPapers, pNow)));
  noteActivity('export', 'Dossier entretien : $rFiled pièces rangées');

  return rFiled;
}
