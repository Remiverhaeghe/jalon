import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/statement_bank.dart';
import 'package:jalon/ui/bank_badge.dart';

void main() {
  test('chaque banque a des initiales et une couleur', () {
    for (final vBank in StatementBank.values) {
      expect(bankInitials(vBank), isNotEmpty);
    }
    expect(bankInitials(StatementBank.societeGenerale), 'SG');
    expect(bankColor(StatementBank.cic), isNot(bankColor(StatementBank.lcl)));
  });

  testWidgets('la pastille affiche les initiales de la banque', (pTester) async {
    await pTester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: BankBadge(bank: StatementBank.cic)),
      ),
    );

    expect(find.text('CIC'), findsOneWidget);
  });
}
