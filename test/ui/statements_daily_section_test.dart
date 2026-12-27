import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/l10n/gen/app_localizations.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/ui/statements_daily_section.dart';

import '../support/localized.dart';

StatementLine _line(int pMonth, int pDay, String pLabel, int pCents) =>
    StatementLine(date: DateTime(2026, pMonth, pDay), label: pLabel, cents: pCents);

Widget _body(List<StatementLine> pLines) => Scaffold(
  body: SingleChildScrollView(
    child: Builder(
      builder: (pContext) => Column(
        children: statementsDailySection(
          pContext,
          AppLocalizations.of(pContext),
          pLines: pLines,
          pRules: const {},
          pNow: DateTime(2026, 12, 20),
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('sans ligne, la section est absente', (pTester) async {
    await pTester.pumpWidget(localized(_body(const [])));

    expect(find.byKey(const Key('statements-daily')), findsNothing);
  });

  testWidgets('petites sorties répétées et commerçant le plus cher', (pTester) async {
    await pTester.pumpWidget(
      localized(
        _body([
          _line(12, 2, 'BOULANGERIE TEST', -450),
          _line(12, 9, 'BOULANGERIE TEST', -500),
          _line(12, 16, 'BOULANGERIE TEST', -350),
          _line(12, 6, 'GARAGE TEST', -20000),
        ]),
      ),
    );

    expect(find.byKey(const Key('daily-leaks')), findsOneWidget);
    expect(find.text('3 petites sorties répétées'), findsOneWidget);
    expect(find.byKey(const Key('daily-upcoming')), findsNothing);
    expect(find.text('GARAGE TEST'), findsOneWidget);
  });
}
