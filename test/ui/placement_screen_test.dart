import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/net_worth.dart';
import 'package:jalon/logic/placement.dart';
import 'package:jalon/state/holdings_store.dart';
import 'package:jalon/state/placement_store.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/placement_screen.dart';

import '../support/localized.dart';

void _tall(WidgetTester pTester) {
  pTester.view.physicalSize = const Size(800, 4000);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
}

Future<SettingsController> _settings() async {
  final vSettings = SettingsController(MemorySettingsStore());
  await vSettings.load();

  return vSettings;
}

void main() {
  testWidgets('sans solde, l\'écran demande le solde et ne propose rien', (pTester) async {
    final vSettings = await _settings();
    await pTester.pumpWidget(localized(PlacementScreen(settings: vSettings)));

    expect(find.byKey(const Key('placement-empty')), findsOneWidget);
    expect(find.byKey(const Key('placement-summary')), findsNothing);
  });

  testWidgets('avec un solde et des dépenses, le plan place le reste dans le Livret A', (
    pTester,
  ) async {
    final vSettings = await _settings();
    await vSettings.setAccountBalance(1000000);
    await vSettings.setPlacementSpent(200000);
    await pTester.pumpWidget(localized(PlacementScreen(settings: vSettings)));

    expect(find.textContaining('À garder sur le compte'), findsOneWidget);
    expect(find.byKey(const Key('placement-line-livretA')), findsOneWidget);
    expect(find.byKey(const Key('placement-line-lep')), findsNothing);
    expect(find.byKey(const Key('placement-gain')), findsOneWidget);
  });

  testWidgets('le droit au LEP fait passer le LEP en premier', (pTester) async {
    final vSettings = await _settings();
    await vSettings.setAccountBalance(500000);
    await pTester.pumpWidget(localized(PlacementScreen(settings: vSettings)));
    await pTester.tap(find.byKey(const Key('placement-lep')));
    await pTester.pump();

    expect(vSettings.placementLep, isTrue);
    expect(find.byKey(const Key('placement-line-lep')), findsOneWidget);
  });

  testWidgets('le long terme est proposé sur demande et les comptes déjà remplis comptent', (
    pTester,
  ) async {
    final vSettings = await _settings();
    await vSettings.setAccountBalance(9000000);
    await vSettings.setHolding(
      const Holding(id: 'a', name: 'Livret A fictif', kind: HoldingKind.available, cents: 2295000),
    );
    await pTester.pumpWidget(localized(PlacementScreen(settings: vSettings)));

    expect(find.byKey(const Key('placement-line-livretA')), findsNothing);
    expect(find.byKey(const Key('placement-left')), findsOneWidget);

    await pTester.tap(find.byKey(const Key('placement-long')));
    await pTester.pump();

    expect(vSettings.placementLongTerm, isTrue);
    expect(find.byKey(const Key('placement-line-lifeInsurance')), findsOneWidget);
  });

  testWidgets('un taux se règle à la main et se garde', (pTester) async {
    _tall(pTester);
    final vSettings = await _settings();
    await vSettings.setAccountBalance(100000);
    await pTester.pumpWidget(localized(PlacementScreen(settings: vSettings)));
    await pTester.tap(find.byKey(const Key('placement-rate-livretA')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('placement-rate-field')), '2,5');
    await pTester.tap(find.byKey(const Key('placement-rate-save')));
    await pTester.pumpAndSettle();

    expect(
      vSettings.placementRates
          .firstWhere((pRate) => pRate.product == SavingsProduct.livretA)
          .rateBp,
      250,
    );
    expect(find.text('2.50 %'), findsOneWidget);
  });

  testWidgets('le solde et les dépenses saisis sont retenus', (pTester) async {
    final vSettings = await _settings();
    await pTester.pumpWidget(localized(PlacementScreen(settings: vSettings)));
    await pTester.enterText(find.byKey(const Key('placement-balance')), '1500');
    await pTester.testTextInput.receiveAction(TextInputAction.done);
    await pTester.pump();
    await pTester.enterText(find.byKey(const Key('placement-spent')), '300,50');
    await pTester.testTextInput.receiveAction(TextInputAction.done);
    await pTester.pump();

    expect(vSettings.accountBalanceCents, 150000);
    expect(vSettings.placementSpentCents, 30050);
  });

  testWidgets('la projection, la précaution et les plafonds s\'affichent', (pTester) async {
    _tall(pTester);
    final vSettings = await _settings();
    await vSettings.setAccountBalance(1000000);
    await vSettings.setPlacementSpent(200000);
    await vSettings.setPlacementMonthly(10000);
    await vSettings.setHolding(
      const Holding(id: 'a', name: 'Livret A fictif', kind: HoldingKind.available, cents: 2295000),
    );
    await pTester.pumpWidget(localized(PlacementScreen(settings: vSettings)));

    expect(find.byKey(const Key('placement-precaution-good')), findsOneWidget);
    expect(find.byKey(const Key('placement-ceiling-livretA')), findsOneWidget);
    expect(vSettings.placementMonthlyCents, 10000);
  });

  testWidgets('sans placement possible, pas de projection', (pTester) async {
    final vSettings = await _settings();
    await vSettings.setAccountBalance(100000);
    await vSettings.setPlacementSpent(100000);
    await pTester.pumpWidget(localized(PlacementScreen(settings: vSettings)));

    expect(find.byKey(const Key('placement-projection')), findsNothing);
    expect(find.byKey(const Key('placement-precaution-bad')), findsOneWidget);
  });
}
