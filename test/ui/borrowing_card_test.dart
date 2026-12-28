import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/loans.dart';
import 'package:jalon/ui/borrowing_card.dart';

import '../support/localized.dart';

void main() {
  testWidgets('la capacité d\'emprunt déduit les crédits en cours', (pTester) async {
    final vLoan = Loan(
      id: 'a',
      name: 'Prêt fictif',
      principalCents: 1200000,
      rateBp: 0,
      months: 12,
      firstPayment: DateTime(2026, 6, 5),
    );
    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: BorrowingCard(loans: [vLoan], now: DateTime(2026, 12, 28)),
        ),
      ),
    );
    await pTester.tap(find.text('Capacité d\'emprunt'));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('borrowing-income')), '4000');
    await pTester.tap(find.byKey(const Key('borrowing-run')));
    await pTester.pump();

    expect(find.byKey(const Key('borrowing-payment')), findsOneWidget);
    expect(find.textContaining('Mensualité possible : 400,00'), findsOneWidget);
    expect(find.byKey(const Key('borrowing-capital')), findsOneWidget);
  });
}
