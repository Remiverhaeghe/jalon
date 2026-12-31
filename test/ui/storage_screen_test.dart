import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/ui/storage_alert_card.dart';
import 'package:jalon/ui/storage_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

Future<PapersController> _papers(MemoryProofStore pProofs) async {
  final vPapers = PapersController(
    MemoryPaperStore(
      PaperData(
        papers: [
          Paper(
            id: 'a',
            folderId: 'f',
            kind: PaperKind.payslip,
            period: DateTime(2026, 11),
            proof: 'a.pdf',
          ),
          Paper(
            id: 'b',
            folderId: 'f',
            kind: PaperKind.payslip,
            period: DateTime(2026, 10),
            proof: 'a.pdf',
          ),
          Paper(id: 'c', folderId: 'f', kind: PaperKind.payslip, period: DateTime(2026, 9)),
        ],
      ),
    ),
    proofs: pProofs,
    clock: () => fixedNow,
  );
  await vPapers.load();

  return vPapers;
}

void main() {
  testWidgets('l\'écran dit la place prise, un fichier partagé ne compte qu\'une fois', (
    pTester,
  ) async {
    final vProofs = MemoryProofStore()
      ..names.add('a.pdf')
      ..sizes['a.pdf'] = 2 * 1024 * 1024;
    final vPapers = await _papers(vProofs);

    await pTester.pumpWidget(localized(StorageScreen(papers: vPapers)));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('storage-total')), findsOneWidget);
    expect(find.text('2,0 Mo'), findsWidgets);
    expect(find.byKey(const Key('storage-old')), findsNothing);
  });

  testWidgets('la carte d\'accueil ne paraît qu\'au-delà de 1 Go', (pTester) async {
    final vSmall = MemoryProofStore()..names.add('a.pdf');
    await pTester.pumpWidget(
      localized(StorageAlertCard(key: const Key('petit'), papers: await _papers(vSmall))),
    );
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('storage-alert')), findsNothing);

    final vBig = MemoryProofStore()
      ..names.add('a.pdf')
      ..sizes['a.pdf'] = 1100 * 1024 * 1024;
    await pTester.pumpWidget(
      localized(StorageAlertCard(key: const Key('gros'), papers: await _papers(vBig))),
    );
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('storage-alert')), findsOneWidget);

    await pTester.tap(find.byKey(const Key('storage-alert')));
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('storage-total')), findsOneWidget);
  });
}
