import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/state/proof_archive.dart';
import 'package:jalon/storage/paper_store.dart';

import '../support/fakes.dart';

void main() {
  test('le PDF réuni se range comme papier « autre » de l\'année, fichier gardé', () async {
    final vProofs = MemoryProofStore();
    final vPapers = PapersController(MemoryPaperStore(), proofs: vProofs, clock: () => fixedNow);
    final vFolder = await vPapers.addFolder('Dossier test');

    final vId = await archiveMergedPdf(
      pPapers: vPapers,
      pFolderId: vFolder.id,
      pBytes: Uint8List.fromList([1, 2, 3]),
      pYear: 2026,
      pNow: fixedNow,
    );

    expect(vId, isNotNull);
    final vPaper = vPapers.papersFor(vFolder.id).single;
    expect(vPaper.kind, PaperKind.other);
    expect(vPaper.period, DateTime(2026));
    expect(vPaper.proof, isNotNull);
    expect(vProofs.restored[vPaper.proof], [1, 2, 3]);
  });

  test('sans réserve de fichiers, rien n\'est rangé', () async {
    final vPapers = PapersController(MemoryPaperStore(), clock: () => fixedNow);
    final vFolder = await vPapers.addFolder('Dossier test');

    expect(
      await archiveMergedPdf(
        pPapers: vPapers,
        pFolderId: vFolder.id,
        pBytes: Uint8List(0),
        pYear: 2026,
        pNow: fixedNow,
      ),
      isNull,
    );
    expect(vPapers.papersFor(vFolder.id), isEmpty);
  });
}
