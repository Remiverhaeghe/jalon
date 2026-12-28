import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/loans.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/state/loans_store.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/statements_loans_section.dart';

import '../support/localized.dart';

void main() {
  testWidgets('la dernière mensualité se lit dans le relevé : retrouvée, pas vue, ou rien', (
    pTester,
  ) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setLoan(
      Loan(
        id: 'a',
        name: 'Prêt fictif',
        principalCents: 12000000,
        rateBp: 0,
        months: 120,
        firstPayment: DateTime(2026, 1, 5),
      ),
    );
    final vNow = DateTime(2026, 12, 20);

    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: StatementsLoansSection(settings: vSettings, now: vNow),
        ),
      ),
    );
    expect(find.byKey(const Key('loan-payment-a')), findsNothing);

    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: StatementsLoansSection(
            settings: vSettings,
            now: vNow,
            lines: [StatementLine(date: DateTime(2026, 12, 5), label: 'x', cents: -100000)],
          ),
        ),
      ),
    );
    expect(find.text('Dernière mensualité retrouvée dans le relevé.'), findsOneWidget);

    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: StatementsLoansSection(
            settings: vSettings,
            now: vNow,
            lines: [StatementLine(date: DateTime(2026, 12, 9), label: 'x', cents: -2000)],
          ),
        ),
      ),
    );
    expect(find.text('Dernière mensualité pas vue dans le relevé.'), findsOneWidget);
  });
}
