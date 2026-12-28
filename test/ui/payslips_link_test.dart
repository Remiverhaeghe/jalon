import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/payslips_screen.dart';

import '../support/localized.dart';

Future<void> _open(WidgetTester pTester, List<StatementLine> pLines) async {
  final vSettings = SettingsController(
    MemorySettingsStore({
      'payslips': [
        {'period': '2026-03-01', 'rate': 138500, 'net': 150000},
        {'period': '2026-04-01', 'rate': 138500},
      ],
    }),
  );
  await vSettings.load();
  await initializeDateFormatting('fr');
  pTester.view.physicalSize = const Size(800, 3200);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await pTester.pumpWidget(
    localized(PayslipsScreen(settings: vSettings, statementLines: Future.value(pLines))),
  );
  await pTester.pumpAndSettle();
}

void main() {
  testWidgets('le salaire retrouvé au relevé est annoncé, son absence aussi', (pTester) async {
    await _open(pTester, [
      StatementLine(date: DateTime(2026, 3, 28), label: 'VIR SALAIRE TEST', cents: 180000),
      StatementLine(date: DateTime(2026, 4, 10), label: 'CARTE SUPERMARCHE', cents: -2000),
    ]);

    expect(find.textContaining('versé le'), findsOneWidget);
    expect(find.textContaining('pas vu au relevé'), findsOneWidget);
  });

  testWidgets('sans relevé lu, aucune mention', (pTester) async {
    await _open(pTester, const []);

    expect(find.textContaining('versé le'), findsNothing);
    expect(find.textContaining('pas vu'), findsNothing);
  });

  testWidgets('un salaire différent du net payé annonce l\'écart', (pTester) async {
    await _open(pTester, [
      StatementLine(date: DateTime(2026, 3, 28), label: 'VIR SALAIRE TEST', cents: 140000),
    ]);

    expect(find.textContaining('avec le bulletin'), findsOneWidget);
  });
}
