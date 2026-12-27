import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jalon/logic/advances.dart';
import 'package:jalon/state/advances_store.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/advances_screen.dart';
import 'package:jalon/ui/statements_advances_section.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  testWidgets('ajouter une avance à deux, rendre une partie, puis la supprimer', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(AdvancesScreen(settings: vSettings, now: fixedNow)));

    await pTester.tap(find.byKey(const Key('advance-add')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('advance-who')), 'Test A');
    await pTester.enterText(find.byKey(const Key('advance-label')), 'Courses test');
    await pTester.enterText(find.byKey(const Key('advance-amount')), '100');
    await pTester.tap(find.byKey(const Key('advance-split')));
    await pTester.tap(find.byKey(const Key('advance-save')));
    await pTester.pumpAndSettle();

    final vOne = vSettings.advances.single;
    expect(vOne.cents, 5000);
    expect(find.byKey(const Key('advances-balance')), findsOneWidget);
    expect(find.byKey(Key('advance-person-${vOne.who}')), findsOneWidget);

    await pTester.tap(find.byKey(Key('advance-${vOne.id}')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('advance-repay-amount')), '20');
    await pTester.tap(find.byKey(const Key('advance-repay-save')));
    await pTester.pumpAndSettle();
    expect(vSettings.advances.single.repaidCents, 2000);

    await pTester.tap(find.byKey(Key('advance-delete-${vOne.id}')));
    await pTester.pumpAndSettle();
    expect(vSettings.advances, isEmpty);
  });

  testWidgets('une avance que je dois, saisie sans « partager », et un champ vide est refusé', (
    pTester,
  ) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(AdvancesScreen(settings: vSettings, now: fixedNow)));

    await pTester.tap(find.byKey(const Key('advance-add')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('advance-save')));
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('advance-who')), findsOneWidget);
    expect(vSettings.advances, isEmpty);

    await pTester.tap(find.text('Je dois'));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('advance-who')), 'Test B');
    await pTester.enterText(find.byKey(const Key('advance-amount')), '30');
    await pTester.tap(find.byKey(const Key('advance-save')));
    await pTester.pumpAndSettle();

    expect(vSettings.advances.single.cents, -3000);
  });

  testWidgets('la rangée des relevés résume et ouvre l\'écran', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setAdvance(
      Advance(id: 'a', who: 'Test A', label: '', cents: 8000, date: DateTime(2026, 12, 1)),
    );
    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: StatementsAdvancesSection(settings: vSettings, now: fixedNow),
        ),
      ),
    );

    expect(find.byKey(const Key('advances-summary')), findsOneWidget);
    await pTester.tap(find.byKey(const Key('advances-open')));
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('advance-add')), findsOneWidget);
  });
}
