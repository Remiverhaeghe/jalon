import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/state/big_payment_store.dart';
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

    await pTester.ensureVisible(find.byTooltip('Apparence'));
    await pTester.pumpAndSettle();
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

    await pTester.ensureVisible(find.byTooltip('Apparence'));
    await pTester.pumpAndSettle();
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

  testWidgets('l\'heure des rappels se choisit parmi 8, 9, 12 et 18 h', (pTester) async {
    final vSettings = await open(pTester);
    expect(vSettings.reminderHour, 9);

    await pTester.ensureVisible(find.byTooltip('Apparence'));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byTooltip('Apparence'));
    await pTester.pumpAndSettle();
    await pTester.scrollUntilVisible(
      find.byKey(const Key('reminder-hour-18')),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await pTester.tap(find.byKey(const Key('reminder-hour-18')));
    await pTester.pumpAndSettle();

    expect(vSettings.reminderHour, 18);
  });

  testWidgets('chaque famille a sa propre heure de rappel, remise à l\'heure générale au besoin', (
    pTester,
  ) async {
    final vSettings = await open(pTester);
    expect(vSettings.familyHours, isEmpty);

    await pTester.ensureVisible(find.byTooltip('Apparence'));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byTooltip('Apparence'));
    await pTester.pumpAndSettle();
    await pTester.scrollUntilVisible(
      find.byKey(const Key('family-hour-warranty')),
      100,
      scrollable: find.byType(Scrollable).last,
    );

    expect(find.byKey(const Key('family-hour-pick-warranty')), findsOneWidget);

    await vSettings.setFamilyHour(DueFamily.warranty, 18);
    await vSettings.setFamilyHour(DueFamily.upkeep, 99);

    expect(vSettings.familyHours, {DueFamily.warranty: 18});

    await vSettings.setFamilyHour(DueFamily.warranty, null);

    expect(vSettings.familyHours, isEmpty);
  });

  testWidgets('le délai de relance se choisit parmi 7, 15 et 30 jours', (pTester) async {
    final vSettings = await open(pTester);
    expect(vSettings.followUpDays, 15);

    await pTester.ensureVisible(find.byTooltip('Apparence'));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byTooltip('Apparence'));
    await pTester.pumpAndSettle();
    await pTester.scrollUntilVisible(
      find.byKey(const Key('followup-30')),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await pTester.tap(find.byKey(const Key('followup-30')));
    await pTester.pumpAndSettle();

    expect(vSettings.followUpDays, 30);
  });

  testWidgets('la notification de relance se coupe depuis la feuille d\'apparence', (
    pTester,
  ) async {
    final vSettings = await open(pTester);

    await pTester.ensureVisible(find.byTooltip('Apparence'));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byTooltip('Apparence'));
    await pTester.pumpAndSettle();
    await pTester.scrollUntilVisible(
      find.byKey(const Key('followup-notify')),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await pTester.tap(find.byKey(const Key('followup-notify')));
    await pTester.pumpAndSettle();

    expect(vSettings.followUpNotify, isFalse);
  });

  testWidgets('la taille du texte et la langue se choisissent dans la feuille', (pTester) async {
    final vSettings = await open(pTester);

    await pTester.ensureVisible(find.byTooltip('Apparence'));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byTooltip('Apparence'));
    await pTester.pumpAndSettle();
    expect(vSettings.textScale, 1);
    expect(vSettings.language, 'system');

    await pTester.scrollUntilVisible(
      find.byKey(const Key('text-scale-130')),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await pTester.tap(find.byKey(const Key('text-scale-130')));
    await pTester.pumpAndSettle();
    await pTester.scrollUntilVisible(
      find.byKey(const Key('language-en')),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await pTester.tap(find.byKey(const Key('language-en')));
    await pTester.pumpAndSettle();

    expect(vSettings.textScale, 1.3);
    expect(vSettings.language, 'en');
  });

  test('taille du texte et langue sont gardées et rechargées', () async {
    final vStore = MemorySettingsStore();
    final vFirst = SettingsController(vStore);
    await vFirst.load();
    await vFirst.setTextScale(1.15);
    await vFirst.setLanguage('fr');
    await vFirst.setLanguage('de');

    final vSecond = SettingsController(vStore);
    await vSecond.load();

    expect(vSecond.textScale, 1.15);
    expect(vSecond.language, 'system');
  });

  testWidgets('le seuil du gros paiement se choisit et se garde', (pTester) async {
    final vSettings = await open(pTester);
    await pTester.ensureVisible(find.byTooltip('Apparence'));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byTooltip('Apparence'));
    await pTester.pumpAndSettle();
    await pTester.scrollUntilVisible(
      find.byKey(const Key('big-payment-pick')),
      100,
      scrollable: find.byType(Scrollable).last,
    );

    expect(vSettings.bigPaymentCents, 0);

    await vSettings.setBigPaymentCents(20000);

    expect(vSettings.bigPaymentCents, 20000);

    await vSettings.setBigPaymentCents(0);

    expect(vSettings.bigPaymentCents, 0);
  });
}
