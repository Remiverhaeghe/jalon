import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jalon/ui/statement_month_strip.dart';

import '../support/localized.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  testWidgets('la frise montre les mois, grise celui qui manque, et renvoie le choix', (
    pTester,
  ) async {
    Set<DateTime>? vChosen;
    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: StatementMonthStrip(
            months: [DateTime(2026, 1), DateTime(2026, 3)],
            selected: const {},
            onChanged: (pMonths) => vChosen = pMonths,
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('statements-month-2026-2')), findsOneWidget);
    expect(find.byKey(const Key('statements-months-missing')), findsOneWidget);
    expect(find.text('Relevé manquant : févr. 26'), findsOneWidget);
    await pTester.tap(find.byKey(const Key('statements-month-2026-2')), warnIfMissed: false);
    expect(vChosen, isNull);

    await pTester.tap(find.byKey(const Key('statements-month-2026-3')));
    expect(vChosen, {DateTime(2026, 3)});

    await pTester.tap(find.byKey(const Key('statements-month-all')));
    expect(vChosen, isEmpty);
  });
}
