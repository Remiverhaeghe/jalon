import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jalon/l10n/gen/app_localizations.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/ui/statements_month_section.dart';

import '../support/localized.dart';

List<StatementLine> _lines() {
  final rLines = <StatementLine>[];
  for (var vIndex = 0; vIndex < 14; vIndex++) {
    final vYear = 2025 + (9 + vIndex) ~/ 12;
    final vMonth = (9 + vIndex) % 12 + 1;
    rLines
      ..add(
        StatementLine(date: DateTime(vYear, vMonth, 3), label: 'PRLV Loyer Test', cents: -60000),
      )
      ..add(
        StatementLine(
          date: DateTime(vYear, vMonth, 12),
          label: 'CARTE Carrefour Test',
          cents: -30000,
        ),
      )
      ..add(
        StatementLine(
          date: DateTime(vYear, vMonth, 20),
          label: 'PRLV Edf Test',
          cents: vMonth == 12 || vMonth == 1 ? -30000 : -4000,
        ),
      );
  }
  rLines.add(
    StatementLine(date: DateTime(2026, 11, 25), label: 'CARTE Garage Test', cents: -50000),
  );

  return rLines;
}

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  testWidgets('mois type, ce qui le fait monter, face à l\'an dernier et saisons', (pTester) async {
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: Builder(
            builder: (pContext) => ListView(
              children: statementsMonthSection(
                pContext,
                AppLocalizations.of(pContext),
                pLines: _lines(),
                pRules: const {},
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('month-typical')), findsOneWidget);
    expect(find.byKey(const Key('month-tipper-0')), findsOneWidget);
    expect(find.textContaining('CARTE Garage Test'), findsOneWidget);
    expect(find.text('Face à l\'an dernier'), findsOneWidget);
    expect(find.byKey(const Key('year-ago-groceries')), findsOneWidget);
    expect(find.text('Familles de saison'), findsOneWidget);
    expect(find.byKey(const Key('season-bills')), findsOneWidget);
  });

  testWidgets('sans assez de relevés, rien ne s\'affiche', (pTester) async {
    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: Builder(
            builder: (pContext) => ListView(
              children: statementsMonthSection(
                pContext,
                AppLocalizations.of(pContext),
                pLines: _lines().take(3).toList(),
                pRules: const {},
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('month-typical')), findsNothing);
    expect(find.text('Familles de saison'), findsNothing);
  });
}
