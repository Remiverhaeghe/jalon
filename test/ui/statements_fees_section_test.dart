import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/ui/statements_fees_section.dart';

import '../support/localized.dart';

void main() {
  testWidgets('les frais bancaires des relevés sont totalisés, rien sans frais', (pTester) async {
    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: StatementsFeesSection(
            lines: [
              StatementLine(
                date: DateTime(2026, 5, 3),
                label: 'COTISATION CARTE VISA',
                cents: -1800,
              ),
              StatementLine(date: DateTime(2026, 6, 3), label: 'AGIOS TRIMESTRE', cents: -450),
            ],
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('statements-fees')), findsOneWidget);
    expect(find.textContaining('Frais bancaires : 22,50'), findsOneWidget);
    expect(find.textContaining('2 lignes'), findsOneWidget);

    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: StatementsFeesSection(
            lines: [StatementLine(date: DateTime(2026, 5, 3), label: 'SUPERMARCHE', cents: -900)],
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('statements-fees')), findsNothing);
  });
}
