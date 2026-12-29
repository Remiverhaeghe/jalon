import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/net_worth.dart';
import 'package:jalon/logic/real_worth.dart';
import 'package:jalon/state/holding_costs_store.dart';
import 'package:jalon/state/holdings_store.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/real_worth_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

void main() {
  testWidgets('les frais se saisissent et le net après impôt s\'affiche par organisme', (
    pTester,
  ) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setHolding(
      Holding(
        id: 'a',
        name: 'Assurance vie fictive',
        kind: HoldingKind.blocked,
        cents: 2000000,
        place: HoldingPlace.lifeInsurance,
        openedOn: DateTime(2022),
      ),
    );
    pTester.view.physicalSize = const Size(800, 3000);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(RealWorthScreen(settings: vSettings, now: fixedNow)));

    expect(find.byKey(const Key('real-org-')), findsOneWidget);
    expect(find.textContaining('Donne le total versé'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('real-holding-a')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('costs-org')), 'Banque fictive');
    await pTester.enterText(find.byKey(const Key('costs-invested')), '15000');
    await pTester.enterText(find.byKey(const Key('costs-fee')), '0,8');
    await pTester.tap(find.byKey(const Key('costs-save')));
    await pTester.pumpAndSettle();

    final vSaved = vSettings.holdingCosts.single;
    expect(vSaved.investedCents, 1500000);
    expect(vSaved.annualFeeBp, 80);
    expect(find.byKey(const Key('real-org-Banque fictive')), findsOneWidget);
    expect(find.textContaining('impôt'), findsWidgets);
  });

  testWidgets('la simulation d\'un retrait donne ce qu\'on touche après impôt', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setHolding(
      Holding(
        id: 'a',
        name: 'Assurance vie fictive',
        kind: HoldingKind.blocked,
        cents: 2000000,
        place: HoldingPlace.lifeInsurance,
        openedOn: DateTime(2022),
      ),
    );
    await vSettings.setHoldingCosts(
      const HoldingCosts(holdingId: 'a', investedCents: 1500000, annualFeeBp: 150),
    );
    pTester.view.physicalSize = const Size(800, 3000);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(RealWorthScreen(settings: vSettings, now: fixedNow)));

    expect(find.textContaining('Frais de gestion'), findsOneWidget);
    expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);

    await pTester.tap(find.byKey(const Key('real-withdraw-a')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('withdraw-amount')), '10000');
    await pTester.pump();

    expect(find.byKey(const Key('withdraw-result')), findsOneWidget);
    expect(find.textContaining('Tu touches'), findsOneWidget);
  });
}
