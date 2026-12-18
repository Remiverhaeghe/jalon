import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/identity_documents.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/ui/identity_section.dart';

import '../support/localized.dart';

void main() {
  Future<PapersController> open(WidgetTester pTester, PaperData pData) async {
    final vPapers = PapersController(MemoryPaperStore(pData), clock: () => DateTime(2026, 12, 18));
    await vPapers.load();
    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: ListenableBuilder(
            listenable: vPapers,
            builder: (_, _) => SingleChildScrollView(
              child: IdentitySection(papers: vPapers, folderId: 'f'),
            ),
          ),
        ),
      ),
    );
    await pTester.pumpAndSettle();

    return vPapers;
  }

  testWidgets('une pièce bientôt expirée montre ce qu\'il faut réunir', (pTester) async {
    await open(
      pTester,
      PaperData(
        identities: [
          IdentityDocument(
            id: 'p',
            folderId: 'f',
            kind: IdentityKind.passport,
            expires: DateTime(2027, 2, 1),
          ),
        ],
      ),
    );

    expect(find.textContaining('à renouveler'), findsOneWidget);
    expect(find.textContaining('Timbre fiscal de 86 €'), findsOneWidget);
  });

  testWidgets('ajouter une pièce puis la supprimer', (pTester) async {
    final vPapers = await open(pTester, const PaperData());

    await pTester.tap(find.byKey(const Key('identity-add')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('identity-label')), 'secours');
    await pTester.tap(find.byKey(const Key('identity-save')));
    await pTester.pumpAndSettle();

    expect(vPapers.identitiesFor('f').single.label, 'secours');
    expect(find.text('Carte d\'identité · secours'), findsOneWidget);

    await pTester.tap(find.text('Carte d\'identité · secours'));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(Key('identity-edit-${vPapers.identitiesFor('f').single.id}')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('identity-remove')));
    await pTester.pumpAndSettle();

    expect(vPapers.identitiesFor('f'), isEmpty);
  });
}
