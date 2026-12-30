import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/state/review_pack.dart';
import 'package:jalon/storage/paper_store.dart';

import '../support/fakes.dart';

void main() {
  test('la fiche est rangée dans un dossier Entretien créé au nom de la personne', () async {
    final vProofs = MemoryProofStore();
    final vPapers = PapersController(MemoryPaperStore(), proofs: vProofs, clock: () => fixedNow);

    final vFiled = await fileReviewPack(
      pPapers: vPapers,
      pOwnerId: 'p1',
      pYear: 2026,
      pFolderName: 'Entretien 2026',
      pSheet: Uint8List.fromList([1, 2, 3]),
      pNow: fixedNow,
    );

    expect(vFiled, 1);
    final vFolder = vPapers.folders.single;
    expect(vFolder.name, 'Entretien 2026');
    expect(vFolder.ownerId, 'p1');
    expect(vPapers.papersFor(vFolder.id), hasLength(1));
  });

  test('un second entretien réutilise le même dossier', () async {
    final vPapers = PapersController(
      MemoryPaperStore(),
      proofs: MemoryProofStore(),
      clock: () => fixedNow,
    );
    for (var vRound = 0; vRound < 2; vRound++) {
      await fileReviewPack(
        pPapers: vPapers,
        pOwnerId: '',
        pYear: 2026,
        pFolderName: 'Entretien 2026',
        pSheet: Uint8List.fromList([vRound]),
        pNow: fixedNow.add(Duration(minutes: vRound)),
      );
    }

    expect(vPapers.folders, hasLength(1));
    expect(vPapers.papersFor(vPapers.folders.single.id), hasLength(2));
  });

  test('sans réserve de fichiers, rien n\'est créé', () async {
    final vPapers = PapersController(MemoryPaperStore(), clock: () => fixedNow);

    final vFiled = await fileReviewPack(
      pPapers: vPapers,
      pOwnerId: '',
      pYear: 2026,
      pFolderName: 'Entretien 2026',
      pSheet: Uint8List(0),
      pNow: fixedNow,
    );

    expect(vFiled, 0);
    expect(vPapers.folders, isEmpty);
  });
}
