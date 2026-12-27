import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jalon/logic/cash_flow.dart';
import 'package:jalon/logic/savings.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/savings_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  testWidgets('un objectif d\'épargne donne le mois où il sera atteint', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(
      localized(SavingsScreen(settings: vSettings, now: fixedNow, suggestedCents: 15000)),
    );

    await pTester.tap(find.byKey(const Key('goal-add')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('goal-name')), 'Réserve test');
    await pTester.enterText(find.byKey(const Key('goal-target')), '1000');
    await pTester.enterText(find.byKey(const Key('goal-saved')), '400');
    await pTester.tap(find.byKey(const Key('goal-save')));
    await pTester.pumpAndSettle();

    final vGoal = vSettings.goals.single;
    expect(vGoal.targetCents, 100000);
    expect(vGoal.monthlyCents, 15000);
    expect(find.textContaining('avril 2027'), findsOneWidget);

    await pTester.tap(find.byKey(Key('goal-delete-${vGoal.id}')));
    await pTester.pumpAndSettle();
    expect(vSettings.goals, isEmpty);
  });

  testWidgets('avec des relevés : feux par mois, rythme réel et objectif automatique', (
    pTester,
  ) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    final vFlow = [
      for (var vMonth = 9; vMonth <= 11; vMonth++)
        CashFlowMonth(
          month: DateTime(2026, vMonth),
          incomeCents: 200000,
          spentCents: 150000,
          savedCents: vMonth == 9 ? 2000 : 8000,
        ),
    ];
    await vSettings.setGoal(
      SavingsGoal(
        id: 'g1',
        name: 'Réserve test',
        targetCents: 100000,
        savedCents: 10000,
        monthlyCents: 5000,
        autoFrom: DateTime(2026, 10),
      ),
    );
    await pTester.pumpWidget(
      localized(
        SavingsScreen(settings: vSettings, now: fixedNow, detectedCents: 6000, flow: vFlow),
      ),
    );

    expect(find.byKey(const Key('savings-lights')), findsOneWidget);
    expect(find.byKey(const Key('savings-light-9')), findsOneWidget);
    expect(find.byKey(const Key('savings-pace')), findsOneWidget);
    expect(find.byKey(const Key('savings-pace-g1')), findsOneWidget);
    expect(find.byKey(const Key('goal-auto-g1')), findsOneWidget);
    expect(find.textContaining('260,00'), findsWidgets);

    await pTester.tap(find.byKey(const Key('goal-g1')));
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('goal-auto')), findsOneWidget);
    await pTester.tap(find.byKey(const Key('goal-auto')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('goal-save')));
    await pTester.pumpAndSettle();

    expect(vSettings.goals.single.autoFrom, isNull);
  });

  testWidgets('un objectif avec échéance dit ce qu\'il faut mettre de côté par mois', (
    pTester,
  ) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await vSettings.setGoal(
      SavingsGoal(
        id: 'f1',
        name: 'Fêtes test',
        targetCents: 60000,
        savedCents: 0,
        dueMonth: DateTime(2027, 6),
      ),
    );
    await pTester.pumpWidget(localized(SavingsScreen(settings: vSettings, now: fixedNow)));

    expect(find.byKey(const Key('goal-needed-f1')), findsOneWidget);
    expect(find.textContaining('100,00'), findsWidgets);

    await pTester.tap(find.byKey(const Key('goal-f1')));
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('goal-due')), findsOneWidget);
  });
}
