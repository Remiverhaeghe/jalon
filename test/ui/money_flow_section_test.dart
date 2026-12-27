import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/ui/money_flow_section.dart';

import '../support/localized.dart';

StatementLine _line(String pLabel, int pCents) =>
    StatementLine(date: DateTime(2026, 11, 5), label: pLabel, cents: pCents);

void main() {
  testWidgets('la barre liste les familles et un toucher montre leurs commerçants', (
    pTester,
  ) async {
    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: SingleChildScrollView(
            child: MoneyFlowSection(
              lines: [
                _line('Salaire fictif', 300000),
                _line('Carrefour', -60000),
                _line('Netflix', -1500),
              ],
              overrides: const {},
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('flow-bar')), findsOneWidget);
    expect(find.byKey(const Key('flow-groceries')), findsOneWidget);
    expect(find.byKey(const Key('flow-left')), findsOneWidget);

    await pTester.tap(find.byKey(const Key('flow-groceries')));
    await pTester.pump();

    expect(find.byKey(const Key('flow-merchant-Carrefour')), findsOneWidget);

    await pTester.tap(find.byKey(const Key('flow-span-3')));
    await pTester.pump();

    expect(find.byKey(const Key('flow-merchant-Carrefour')), findsNothing);
  });

  testWidgets('sans opération, rien', (pTester) async {
    await pTester.pumpWidget(
      localized(
        const Scaffold(
          body: MoneyFlowSection(lines: [], overrides: {}),
        ),
      ),
    );

    expect(find.byKey(const Key('flow-title')), findsNothing);
  });
}
