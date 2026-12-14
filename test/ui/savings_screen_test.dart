import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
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
}
