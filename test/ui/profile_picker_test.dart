import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/profiles.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/profile_picker.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

Future<(ItemsController, SettingsController)> open(
  WidgetTester pTester, {
  List<Profile> pProfiles = const [],
}) async {
  final vItems = ItemsController(
    MemoryItemStore([sampleUpkeep(pId: 'a'), sampleUpkeep(pId: 'b').copyWith(ownerId: 'frere')]),
    clock: () => fixedNow,
  );
  await vItems.load();
  final vSettings = SettingsController(MemorySettingsStore());
  await vSettings.load();
  for (final vProfile in pProfiles) {
    await vSettings.setProfile(vProfile);
  }
  await pTester.pumpWidget(
    localized(
      Scaffold(
        body: ProfilePicker(settings: vSettings, items: vItems),
      ),
    ),
  );

  return (vItems, vSettings);
}

void main() {
  const vFrere = Profile(id: 'frere', name: 'Mon frère');

  testWidgets('sans proche, seul le bouton d\'ajout est là, et on voit ses éléments', (
    pTester,
  ) async {
    final (vItems, _) = await open(pTester);

    expect(find.byKey(const Key('profile-me')), findsNothing);
    expect(find.byKey(const Key('profile-add')), findsOneWidget);
    expect(vItems.items.map((vItem) => vItem.id), ['a']);
    expect(vItems.allItems, hasLength(2));
  });

  testWidgets('ajouter un proche le montre aussitôt, et un élément neuf lui revient', (
    pTester,
  ) async {
    final (vItems, vSettings) = await open(pTester);

    await pTester.tap(find.byKey(const Key('profile-add')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('profile-last')), 'Exemple');
    await pTester.enterText(find.byKey(const Key('profile-first')), 'Papa');
    await pTester.tap(find.byKey(const Key('profile-relation')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.text('Parent').last);
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('profile-save')));
    await pTester.pumpAndSettle();

    expect(vSettings.profiles.single.name, 'Papa Exemple');
    expect(vSettings.profiles.single.lastName, 'Exemple');
    expect(vSettings.profiles.single.relation, ProfileRelation.parent);
    expect(vItems.view.ownerId, vSettings.profiles.single.id);
    expect(vItems.items, isEmpty);

    await vItems.save(sampleSubscription(pId: 'n'));
    expect(vItems.byId('n')!.ownerId, vSettings.profiles.single.id);
    expect(find.text('Papa Exemple'), findsOneWidget);
  });

  testWidgets('les pastilles changent de profil, jusqu\'à « tous »', (pTester) async {
    final (vItems, vSettings) = await open(pTester, pProfiles: const [vFrere]);
    expect(find.text('Mon frère'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('profile-frere')));
    await pTester.pump();
    expect(vItems.items.map((vItem) => vItem.id), ['b']);
    expect(vSettings.profileView.ownerId, 'frere');

    await pTester.tap(find.byKey(const Key('profile-all')));
    await pTester.pump();
    expect(vItems.items, hasLength(2));
    expect(vSettings.profileView.isAll, isTrue);

    await pTester.tap(find.byKey(const Key('profile-me')));
    await pTester.pump();
    expect(vItems.items.map((vItem) => vItem.id), ['a']);
  });

  testWidgets('un appui long renomme, et retirer rend ses éléments à « moi »', (pTester) async {
    final (vItems, vSettings) = await open(pTester, pProfiles: const [vFrere]);

    await pTester.longPress(find.byKey(const Key('profile-frere')));
    await pTester.pumpAndSettle();
    // Le nom d'avant les deux champs se range dans le prénom : rien ne se perd
    expect(
      pTester.widget<TextField>(find.byKey(const Key('profile-first'))).controller!.text,
      'Mon frère',
    );
    await pTester.enterText(find.byKey(const Key('profile-first')), 'Grand frère');
    await pTester.tap(find.byKey(const Key('profile-save')));
    await pTester.pumpAndSettle();
    expect(vSettings.profiles.single.name, 'Grand frère');

    await pTester.longPress(find.byKey(const Key('profile-frere')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('profile-remove')));
    await pTester.pumpAndSettle();

    expect(vSettings.profiles, isEmpty);
    expect(vItems.view.ownerId, Profile.meId);
    expect(vItems.items, hasLength(2));
  });

  testWidgets('un nom vide n\'ajoute personne', (pTester) async {
    final (_, vSettings) = await open(pTester);

    await pTester.tap(find.byKey(const Key('profile-add')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('profile-save')));
    await pTester.pumpAndSettle();

    expect(vSettings.profiles, isEmpty);
  });
}
