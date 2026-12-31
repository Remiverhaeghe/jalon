import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jalon/logic/payslips.dart';
import 'package:jalon/state/job_activity_store.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/leave_planner_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

Future<SettingsController> _settings(int pPercent) async {
  final vSettings = SettingsController(MemorySettingsStore());
  await vSettings.load();
  await vSettings.setActivity('', pPercent);

  return vSettings;
}

Future<void> _open(WidgetTester pTester, SettingsController pSettings, DateTime pNow) async {
  pTester.view.physicalSize = const Size(800, 3200);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await initializeDateFormatting('fr');
  await pTester.pumpWidget(
    localized(
      LeavePlannerScreen(
        settings: pSettings,
        ownerId: '',
        slips: [PayslipFacts(period: DateTime(2026, 11), baseCents: 410000)],
        now: pNow,
      ),
    ),
  );
  await pTester.pump();
}

void main() {
  testWidgets('à 80 %, un rappel demande le jour non travaillé puis explique son décompte', (
    pTester,
  ) async {
    await _open(pTester, await _settings(80), DateTime(2026, 4, 1));

    expect(find.byKey(const Key('leave-off-1')), findsOneWidget);
    expect(find.textContaining('Choisis ton jour non travaillé'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('leave-off-1')));
    await pTester.pump();

    expect(find.textContaining('Choisis ton jour non travaillé'), findsNothing);
    expect(find.textContaining('décompté quand il tombe dans le repos'), findsOneWidget);
  });

  testWidgets('à 100 %, aucun jour non travaillé n\'est demandé', (pTester) async {
    await _open(pTester, await _settings(100), DateTime(2026, 4, 1));

    expect(find.byKey(const Key('leave-off-hint')), findsNothing);
  });

  testWidgets('fin d\'année : année suivante ouverte, année vide signalée', (pTester) async {
    await _open(pTester, await _settings(100), DateTime(2026, 12, 30));

    expect(pTester.widget<ChoiceChip>(find.byKey(const Key('leave-year-2027'))).selected, isTrue);

    await pTester.tap(find.byKey(const Key('leave-year-2026')));
    await pTester.pump();

    expect(find.byKey(const Key('leave-none')), findsOneWidget);
    expect(find.text('Aucune période intéressante sur cette année.'), findsOneWidget);
  });
}
