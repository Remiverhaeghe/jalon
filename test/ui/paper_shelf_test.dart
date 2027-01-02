import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/storage/proof_store.dart';
import 'package:jalon/ui/paper_shelf.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

void main() {
  testWidgets('l\'étagère montre les documents du sujet, pas les autres', (pTester) async {
    final vProofs = MemoryProofStore(next: 'b1.pdf');
    final vPapers = PapersController(MemoryPaperStore(), proofs: vProofs, clock: () => fixedNow);
    final vFolder = await vPapers.addFolder('Dossier test');
    await vPapers.addPaper(
      vFolder.id,
      PaperKind.payslip,
      DateTime(2026, 11),
      pSource: ProofSource.camera,
    );
    vProofs.next = 'a1.pdf';
    await vPapers.addPaper(
      vFolder.id,
      PaperKind.taxNotice,
      DateTime(2026),
      pSource: ProofSource.camera,
    );

    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: PaperShelf(papers: vPapers, kinds: const {PaperKind.payslip}),
        ),
      ),
    );

    expect(find.byKey(const Key('paper-shelf')), findsOneWidget);
    expect(find.text('Documents gardés'), findsOneWidget);
    expect(find.byType(ActionChip), findsOneWidget);
  });

  testWidgets('sans document du sujet, l\'étagère disparaît', (pTester) async {
    final vPapers = PapersController(MemoryPaperStore(), clock: () => fixedNow);
    await vPapers.addFolder('Dossier test');

    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: PaperShelf(papers: vPapers, kinds: const {PaperKind.payslip}),
        ),
      ),
    );

    expect(find.byKey(const Key('paper-shelf')), findsNothing);
  });
}
