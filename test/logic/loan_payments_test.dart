import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/loan_payments.dart';
import 'package:jalon/logic/loans.dart';
import 'package:jalon/logic/statement.dart';

void main() {
  final vLoan = Loan(
    id: 'a',
    name: 'Prêt fictif',
    principalCents: 12000000,
    rateBp: 0,
    months: 120,
    firstPayment: DateTime(2026, 1, 5),
  );
  final vNow = DateTime(2026, 12, 20);
  StatementLine vLine(DateTime pDate, int pCents) =>
      StatementLine(date: pDate, label: 'x', cents: pCents);

  test('un débit de la mensualité autour du 5 : vue', () {
    expect(
      loanPaymentState(vLoan, [vLine(DateTime(2026, 12, 5), -100000)], vNow),
      LoanPaymentState.seen,
    );
  });

  test('une mensualité avec assurance dans la tolérance reste vue, au-delà elle manque', () {
    expect(
      loanPaymentState(vLoan, [vLine(DateTime(2026, 12, 6), -108000)], vNow),
      LoanPaymentState.seen,
    );
    expect(
      loanPaymentState(vLoan, [vLine(DateTime(2026, 12, 6), -130000)], vNow),
      LoanPaymentState.missing,
    );
  });

  test('un crédit versé à la place d\'un débit ne compte pas', () {
    expect(
      loanPaymentState(vLoan, [vLine(DateTime(2026, 12, 5), 100000)], vNow),
      LoanPaymentState.missing,
    );
  });

  test(
    'sans relevé du mois, on ne sait pas ; avant la période de grâce on regarde le mois d\'avant',
    () {
      expect(loanPaymentState(vLoan, const [], vNow), LoanPaymentState.unknown);
      expect(
        loanPaymentState(vLoan, [vLine(DateTime(2026, 11, 5), -100000)], DateTime(2026, 12, 6)),
        LoanPaymentState.seen,
      );
    },
  );

  test('avant la première mensualité ou après la dernière : inconnue', () {
    expect(
      loanPaymentState(vLoan, [vLine(DateTime(2025, 12, 5), -100000)], DateTime(2025, 12, 20)),
      LoanPaymentState.unknown,
    );
    expect(
      loanPaymentState(vLoan, [vLine(DateTime(2040, 1, 5), -100000)], DateTime(2040, 1, 20)),
      LoanPaymentState.unknown,
    );
  });
}
