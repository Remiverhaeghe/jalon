import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/duplicate_papers.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/state/paper_dedupe.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/storage/paper_store.dart';

import '../support/fakes.dart';

void main() {
  test('fusionner les doublons garde les papiers et efface le fichier en trop', () async {
    final vProofs = MemoryProofStore()
      ..names.addAll(['a.pdf', 'b.pdf'])
      ..digests['a.pdf'] = 'x'
      ..digests['b.pdf'] = 'x'
      ..sizes['a.pdf'] = 400
      ..sizes['b.pdf'] = 400;
    final vPapers = PapersController(
      MemoryPaperStore(
        PaperData(
          papers: [
            Paper(
              id: 'a',
              folderId: 'f',
              kind: PaperKind.payslip,
              period: DateTime(2026, 1),
              proof: 'a.pdf',
            ),
            Paper(
              id: 'b',
              folderId: 'f',
              kind: PaperKind.payslip,
              period: DateTime(2026, 2),
              proof: 'b.pdf',
            ),
          ],
        ),
      ),
      proofs: vProofs,
    );
    await vPapers.load();

    final vGroups = duplicateGroups(await digestedPapers(vPapers));
    final vSaved = await mergeDuplicates(vPapers, vGroups);

    expect(vSaved, 400);
    expect(vPapers.data.papers.map((pOne) => pOne.proof), ['a.pdf', 'a.pdf']);
    expect(vProofs.removed, ['b.pdf']);
    expect(await mergeDuplicates(vPapers, const []), 0);
  });

  test('sans stockage de fichiers, rien à comparer', () async {
    final vPapers = PapersController(MemoryPaperStore(const PaperData()));
    await vPapers.load();

    expect(await digestedPapers(vPapers), isEmpty);
  });
}
