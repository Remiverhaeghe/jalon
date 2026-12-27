import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/l10n/gen/app_localizations.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/ui/statements_check_section.dart';

import '../support/localized.dart';

StatementLine _line(int pMonth, int pDay) =>
    StatementLine(date: DateTime(2026, pMonth, pDay), label: 'CARREFOUR MARKET', cents: -2000);

Widget _body(List<StatementLine> pLines) => Scaffold(
  body: Builder(
    builder: (pContext) => Column(
      children: statementsCheckSection(pContext, AppLocalizations.of(pContext), pLines: pLines),
    ),
  ),
);

void main() {
  testWidgets('rien à signaler : la section est absente', (pTester) async {
    await pTester.pumpWidget(localized(_body([_line(1, 3), _line(2, 3)])));

    expect(find.byKey(const Key('statements-check')), findsNothing);
  });

  testWidgets('un doublon et un mois manquant sont signalés', (pTester) async {
    await pTester.pumpWidget(localized(_body([_line(1, 3), _line(1, 3), _line(3, 3)])));

    expect(find.byKey(const Key('statements-check')), findsOneWidget);
    expect(find.text('1 ligne en double possible'), findsOneWidget);
    expect(find.byKey(const Key('check-missing')), findsOneWidget);
  });
}
