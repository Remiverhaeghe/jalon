import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/profiles.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/papers_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

Future<(PapersController, ItemsController, SettingsController)> open(WidgetTester pTester) async {
  final vPapers = PapersController(
    MemoryPaperStore(
      const PaperData(
        folders: [
          PaperFolder(id: 'a', name: 'Mes papiers'),
          PaperFolder(id: 'b', name: 'Papiers du frère', ownerId: 'frere'),
        ],
      ),
    ),
    clock: () => fixedNow,
  );
  await vPapers.load();
  final vItems = ItemsController(MemoryItemStore(), clock: () => fixedNow);
  await vItems.load();
  final vSettings = SettingsController(MemorySettingsStore());
  await vSettings.load();
  await vSettings.setProfile(const Profile(id: 'frere', name: 'Mon frère'));
  pTester.view.physicalSize = const Size(800, 3200);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await pTester.pumpWidget(
    localized(PapersScreen(papers: vPapers, items: vItems, settings: vSettings)),
  );

  return (vPapers, vItems, vSettings);
}

void main() {
  testWidgets('la liste suit le profil montré', (pTester) async {
    final (_, vItems, _) = await open(pTester);
    expect(find.text('Mes papiers'), findsOneWidget);
    expect(find.text('Papiers du frère'), findsNothing);

    vItems.view = const ProfileView.only('frere');
    await pTester.pump();
    expect(find.text('Mes papiers'), findsNothing);
    expect(find.text('Papiers du frère'), findsOneWidget);

    vItems.view = const ProfileView.all();
    await pTester.pump();
    expect(find.text('Mes papiers'), findsOneWidget);
    expect(find.text('Papiers du frère'), findsOneWidget);
  });

  testWidgets('un dossier neuf va au profil montré', (pTester) async {
    final (vPapers, vItems, _) = await open(pTester);
    vItems.view = const ProfileView.only('frere');
    await pTester.pump();

    await pTester.tap(find.byKey(const Key('new-folder')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('folder-name')), 'Santé');
    await pTester.tap(find.byKey(const Key('folder-save')));
    await pTester.pumpAndSettle();

    expect(vPapers.folders.last.ownerId, 'frere');
  });

  testWidgets('un appui long range un dossier chez un proche', (pTester) async {
    final (vPapers, _, _) = await open(pTester);

    await pTester.longPress(find.byKey(const Key('folder-a')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('move-to-frere')));
    await pTester.pumpAndSettle();

    expect(vPapers.folderById('a')!.ownerId, 'frere');
  });

  testWidgets('l\'ordonnance d\'un adulte va dans son dossier, le bouton n'est plus sur l'écran', (
    pTester,
  ) async {
    final (vPapers, vItems, _) = await open(pTester);
    vItems.view = const ProfileView.all();
    await pTester.pump();
    expect(find.byKey(const Key('child-prescription')), findsNothing);

    vItems.view = const ProfileView.only('frere');
    await pTester.pump();
    await pTester.tap(find.byKey(const Key('open-person-actions')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('person-action-prescription')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('prescription-label')), 'Gouttes');
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('prescription-ok')));
    await pTester.pump();
    await pTester.pump(const Duration(milliseconds: 500));

    final vTodo = vPapers.data.todos.single;
    expect(vTodo.title, contains('Gouttes'));
    expect(vPapers.folders.firstWhere((v) => v.id == vTodo.folderId).ownerId, 'frere');
  });
}
