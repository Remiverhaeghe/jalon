import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jalon/logic/identity_documents.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/ui/identity_timeline_screen.dart';

import '../support/localized.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  Future<PapersController> build(List<IdentityDocument> pDocs) async {
    final vPapers = PapersController(
      MemoryPaperStore(
        PaperData(
          folders: const [PaperFolder(id: 'a', name: 'Marc Fictif')],
          identities: pDocs,
        ),
      ),
      clock: () => DateTime(2027, 1, 2),
    );
    await vPapers.load();

    return vPapers;
  }

  testWidgets('la frise montre un feu et les jours de chaque pièce', (pTester) async {
    final vPapers = await build([
      IdentityDocument(
        id: 'i1',
        folderId: 'a',
        kind: IdentityKind.passport,
        expires: DateTime(2027, 2, 1),
      ),
      IdentityDocument(
        id: 'i2',
        folderId: 'a',
        kind: IdentityKind.idCard,
        expires: DateTime(2026, 12, 30),
      ),
    ]);
    await pTester.pumpWidget(localized(IdentityTimelineScreen(papers: vPapers)));

    expect(find.byKey(const Key('identity-light-i1-renewSoon')), findsOneWidget);
    expect(find.byKey(const Key('identity-light-i2-expired')), findsOneWidget);
    expect(find.text('30 j'), findsOneWidget);
    expect(find.text('3 j de retard'), findsOneWidget);
  });

  testWidgets('sans pièce qui expire, la frise le dit', (pTester) async {
    final vPapers = await build(const []);
    await pTester.pumpWidget(localized(IdentityTimelineScreen(papers: vPapers)));

    expect(find.byKey(const Key('identity-timeline-empty')), findsOneWidget);
  });
}
