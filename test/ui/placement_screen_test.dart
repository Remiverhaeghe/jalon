import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/net_worth.dart';
import 'package:jalon/logic/placement.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/state/holdings_store.dart';
import 'package:jalon/state/placement_store.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/state/tax_notice_settings.dart';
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

  testWidgets('l\'avis d\'impôt dit seul si on a droit au LEP', (pTester) async {
    final vSettings = await _settings();
    await vSettings.setAccountBalance(500000);
    await vSettings.setTaxNotice(pIncomeCents: 2000000, pParts: 1);
    await pTester.pumpWidget(localized(PlacementScreen(settings: vSettings)));

    expect(find.byKey(const Key('placement-lep')), findsNothing);
    expect(find.text('Droit au LEP : oui'), findsOneWidget);
    expect(find.byKey(const Key('placement-line-lep')), findsOneWidget);

    await vSettings.setTaxNotice(pIncomeCents: 3000000, pParts: 1);
    await pTester.pump();

    expect(find.text('Pas de droit au LEP'), findsOneWidget);
    expect(find.byKey(const Key('placement-line-lep')), findsNothing);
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
    expect(find.text('2.50 %'), findsWidgets);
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

  testWidgets('les champs vides se remplissent d\'après les relevés, et Annuler les vide', (
    pTester,
  ) async {
    _tall(pTester);
    final vSettings = await _settings();
    await vSettings.setHolding(
      const Holding(id: 'c', name: 'Compte courant', kind: HoldingKind.available, cents: 400000),
    );
    final vLines = Future.value([
      StatementLine(date: DateTime(2026, 4, 1), label: 'SALAIRE', cents: 300000),
      StatementLine(date: DateTime(2026, 4, 5), label: 'CARTE COURSES', cents: -200000),
    ]);
    await pTester.pumpWidget(
      localized(PlacementScreen(settings: vSettings, statementLines: vLines)),
    );
    await pTester.pumpAndSettle();

    expect(vSettings.accountBalanceCents, 400000);
    expect(vSettings.placementSpentCents, 200000);
    expect(vSettings.placementMonthlyCents, 50000);
    expect(find.byKey(const Key('placement-auto-note')), findsOneWidget);

    await pTester.tap(find.text('Annuler'));
    await pTester.pumpAndSettle();

    expect(vSettings.accountBalanceCents, isNull);
    expect(vSettings.placementSpentCents, 0);
    expect(find.byKey(const Key('placement-auto-note')), findsNothing);
  });

  testWidgets('ce que l\'utilisateur a saisi n\'est pas écrasé', (pTester) async {
    final vSettings = await _settings();
    await vSettings.setAccountBalance(123400);
    await vSettings.setPlacementSpent(150000);
    await vSettings.setPlacementMonthly(10000);
    final vLines = Future.value([
      StatementLine(date: DateTime(2026, 4, 5), label: 'CARTE COURSES', cents: -200000),
    ]);
    await pTester.pumpWidget(
      localized(PlacementScreen(settings: vSettings, statementLines: vLines)),
    );
    await pTester.pumpAndSettle();

    expect(vSettings.accountBalanceCents, 123400);
    expect(vSettings.placementSpentCents, 150000);
    expect(find.byKey(const Key('placement-auto-note')), findsNothing);
  });
}
