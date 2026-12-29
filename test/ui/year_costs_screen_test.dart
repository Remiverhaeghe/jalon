import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/loans.dart';
import 'package:jalon/state/loans_store.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/year_costs_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

void main() {
  testWidgets('l\'écran montre le total de l\'année et les trois parts', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setLoan(
      Loan(
        id: 'c',
        name: 'Crédit fictif',
        principalCents: 20000000,
        rateBp: 300,
        months: 240,
        firstPayment: DateTime(2024, 1, 5),
        insuranceCents: 2400000,
      ),
    );
    pTester.view.physicalSize = const Size(800, 3000);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(YearCostsScreen(settings: vSettings, now: fixedNow)));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('year-costs-total')), findsOneWidget);
    expect(find.byKey(const Key('year-costs-loans')), findsOneWidget);
    expect(find.byKey(const Key('year-costs-invest')), findsOneWidget);
    expect(find.byKey(const Key('year-costs-bank')), findsOneWidget);
    expect(find.textContaining('Ce que ça me coûte'), findsOneWidget);
    expect(find.byKey(const Key('year-costs-y-2026')), findsOneWidget);
    expect(find.byKey(const Key('year-costs-y-2023')), findsOneWidget);
  });

  testWidgets('la différence avec l\'an dernier s\'affiche quand les intérêts baissent', (
    pTester,
  ) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setLoan(
      Loan(
        id: 'c',
        name: 'Crédit fictif',
        principalCents: 20000000,
        rateBp: 300,
        months: 240,
        firstPayment: DateTime(2024, 1, 5),
      ),
    );
    await pTester.pumpWidget(localized(YearCostsScreen(settings: vSettings, now: fixedNow)));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('year-costs-delta')), findsOneWidget);
    expect(find.textContaining("l'an dernier"), findsOneWidget);
  });
}
