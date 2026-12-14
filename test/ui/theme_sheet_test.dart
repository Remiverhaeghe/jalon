import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/home_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

void main() {
  Future<SettingsController> open(WidgetTester pTester, {bool pWithSettings = true}) async {
    final vItems = ItemsController(MemoryItemStore(), clock: () => fixedNow);
    await vItems.load();
    final vSettings = SettingsController(MemorySettingsStore());
    await pTester.pumpWidget(
      localized(HomeScreen(items: vItems, settings: pWithSettings ? vSettings : null)),
    );

    return vSettings;
  }

  testWidgets('le bouton Apparence propose trois choix et range celui qu\'on touche', (
    pTester,
  ) async {
    final vSettings = await open(pTester);

    await pTester.tap(find.byTooltip('Apparence'));
    await pTester.pumpAndSettle();
    expect(find.text('Comme le téléphone'), findsOneWidget);
    expect(find.text('Clair'), findsOneWidget);

    await pTester.tap(find.text('Sombre'));
    await pTester.pumpAndSettle();

    expect(vSettings.themeMode, ThemeMode.dark);
  });

  testWidgets('sans réglages, le bouton Apparence n\'apparaît pas', (pTester) async {
    await open(pTester, pWithSettings: false);

    expect(find.byTooltip('Apparence'), findsNothing);
  });

  testWidgets('couper les rappels d\'une famille le range dans les réglages', (pTester) async {
    final vSettings = await open(pTester);

    await pTester.tap(find.byTooltip('Apparence'));
    await pTester.pumpAndSettle();
    await pTester.scrollUntilVisible(
      find.byKey(const Key('notify-warranty')),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await pTester.tap(find.byKey(const Key('notify-warranty')));
    await pTester.pumpAndSettle();

    expect(vSettings.mutedFamilies, {DueFamily.warranty});

    await pTester.tap(find.byKey(const Key('notify-warranty')));
    await pTester.pumpAndSettle();
    expect(vSettings.mutedFamilies, isEmpty);
  });
}
