import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/money.dart';
import 'package:jalon/logic/net_worth.dart';
import 'package:jalon/state/holdings_store.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/holdings_screen.dart';
import 'package:jalon/ui/market_savings_screen.dart';
import 'package:jalon/ui/money_overview_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

Future<SettingsController> _settings(List<Holding> pHoldings) async {
  final vSettings = SettingsController(MemorySettingsStore());
  await vSettings.load();
  for (final vHolding in pHoldings) {
    await vSettings.setHolding(vHolding);
  }

  return vSettings;
}

void main() {
  final vHoldings = [
    Holding(
      id: 'pee',
      name: 'PEE exemple',
      kind: HoldingKind.blocked,
      cents: 200000,
      updatedOn: DateTime(2026, 12, 1),
    ),
    Holding(
      id: 'pea',
      name: 'PEA exemple',
      kind: HoldingKind.blocked,
      cents: 300000,
      updatedOn: DateTime(2026, 3, 1),
    ),
    const Holding(id: 'liv', name: 'Livret exemple', kind: HoldingKind.available, cents: 1000),
  ];

  testWidgets('l\'écran montre les totaux et un feu par produit, le plus en retard d\'abord', (
    pTester,
  ) async {
    final vSettings = await _settings(vHoldings);
    await pTester.pumpWidget(localized(MarketSavingsScreen(settings: vSettings, now: fixedNow)));

    expect(find.byKey(const Key('market-totals')), findsOneWidget);
    expect(find.text(formatMoney(200000, pLanguage: 'fr')), findsWidgets);
    expect(find.text(formatMoney(300000, pLanguage: 'fr')), findsWidgets);
    expect(find.byKey(const Key('market-light-pea-bad')), findsOneWidget);
    expect(find.byKey(const Key('market-light-pee-good')), findsOneWidget);
    expect(find.byKey(const Key('market-product-liv')), findsNothing);
    expect(
      pTester.getTopLeft(find.byKey(const Key('market-product-pea'))).dy,
      lessThan(pTester.getTopLeft(find.byKey(const Key('market-product-pee'))).dy),
    );
  });

  testWidgets('un produit sans date est dit sans date et ouvre les comptes', (pTester) async {
    final vSettings = await _settings([
      const Holding(id: 'cto', name: 'CTO exemple', kind: HoldingKind.available, cents: 5000),
    ]);
    await pTester.pumpWidget(localized(MarketSavingsScreen(settings: vSettings, now: fixedNow)));

    expect(find.text('Date de la valeur inconnue'), findsOneWidget);
    expect(find.byKey(const Key('market-light-cto-watch')), findsOneWidget);

    await pTester.tap(find.byKey(const Key('market-product-cto')));
    await pTester.pumpAndSettle();

    expect(find.byType(HoldingsScreen), findsOneWidget);
  });

  testWidgets('sans produit, l\'écran le dit', (pTester) async {
    final vSettings = await _settings([]);
    await pTester.pumpWidget(localized(MarketSavingsScreen(settings: vSettings, now: fixedNow)));

    expect(find.byKey(const Key('market-empty')), findsOneWidget);
  });

  testWidgets('« Ma situation » ajoute la tuile avec son feu, et elle ouvre l\'écran', (
    pTester,
  ) async {
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    final vSettings = await _settings(vHoldings);
    await pTester.pumpWidget(localized(MoneyOverviewScreen(settings: vSettings, now: fixedNow)));

    expect(find.byKey(const Key('money-market-bad')), findsOneWidget);
    expect(find.text(formatMoney(500000, pLanguage: 'fr')), findsWidgets);

    await pTester.tap(find.byKey(const Key('money-market')));
    await pTester.pumpAndSettle();

    expect(find.byType(MarketSavingsScreen), findsOneWidget);
  });

  testWidgets('« Ma situation » sans bourse ni épargne salariale n\'a pas la tuile', (
    pTester,
  ) async {
    final vSettings = await _settings([vHoldings.last]);
    await pTester.pumpWidget(localized(MoneyOverviewScreen(settings: vSettings, now: fixedNow)));

    expect(find.byKey(const Key('money-market')), findsNothing);
  });
}
