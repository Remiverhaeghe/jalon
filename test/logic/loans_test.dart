import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/loans.dart';

Loan _loan({int pRate = 600}) => Loan(
  id: 'l1',
  name: 'Prêt test',
  principalCents: 1000000,
  rateBp: pRate,
  months: 12,
  firstPayment: DateTime(2026, 1, 15),
);

void main() {
  final vNow = DateTime(2026, 6, 20);

  test('mensualité : avec et sans intérêts', () {
    expect(_loan().paymentCents, 86066);
    expect(_loan(pRate: 0).paymentCents, 83333);
    expect(paymentFor(1000, 0, 0), 1000);
  });

  test('mensualités passées, selon le jour du mois', () {
    final vLoan = _loan();

    expect(vLoan.paidCount(DateTime(2025, 12, 1)), 0);
    expect(vLoan.paidCount(DateTime(2026, 1, 14)), 0);
    expect(vLoan.paidCount(DateTime(2026, 1, 15)), 1);
    expect(vLoan.paidCount(vNow), 6);
    expect(vLoan.paidCount(DateTime(2030, 1, 1)), 12);
    expect(vLoan.endMonth, DateTime(2026, 12));
  });

  test('capital restant et intérêts au sixième mois', () {
    final vState = loanState(_loan(), vNow);

    expect(vState.remainingCents, 507483);
    expect(vState.interestPaidCents, 23879);
    expect(vState.interestLeftCents, 8917);
    expect(vState.paymentsLeft, 6);
    expect(vState.finished, isFalse);
  });

  test('un crédit fini ne doit plus rien', () {
    final vState = loanState(_loan(), DateTime(2027, 6, 1));

    expect(vState.finished, isTrue);
    expect(vState.remainingCents, 0);
    expect(earlyRepayment(_loan(), DateTime(2027, 6, 1), 1000), isNull);
    expect(refinance(_loan(), DateTime(2027, 6, 1), 300), isNull);
  });

  test('un remboursement anticipé raccourcit la durée et économise des intérêts', () {
    final vResult = earlyRepayment(_loan(), vNow, 200000)!;

    expect(vResult.monthsSaved, 2);
    expect(vResult.interestSavedCents, 5312);
    expect(vResult.newPaymentsLeft, 4);
  });

  test('tout rembourser d\'un coup, ou ne rien verser', () {
    final vAll = earlyRepayment(_loan(), vNow, 600000)!;

    expect(vAll.newPaymentsLeft, 0);
    expect(vAll.monthsSaved, 6);
    expect(vAll.interestSavedCents, 8917);
    expect(earlyRepayment(_loan(), vNow, 0), isNull);
  });

  test('un rachat à 3 % : gain avec ou sans frais', () {
    final vFree = refinance(_loan(), vNow, 300)!;
    final vWithFees = refinance(_loan(), vNow, 300, pFeesCents: 10000)!;

    expect(vFree.newPaymentCents, 85322);
    expect(vFree.paymentDeltaCents, -744);
    expect(vFree.gainCents, 4466);
    expect(vWithFees.gainCents, -5534);
  });

  test('JSON : aller-retour, entrées abîmées écartées', () {
    final vBack = loansFromJson(loansToJson([_loan()])).single;

    expect(vBack.principalCents, 1000000);
    expect(vBack.firstPayment, DateTime(2026, 1, 15));
    expect(loansFromJson('x'), isEmpty);
    expect(Loan.fromJson({'id': 'a', 'name': 'x', 'principal': 0}), isNull);
    expect(Loan.fromJson(1), isNull);
  });

  test('les intérêts d\'une année se somment jusqu\'au total des intérêts payés', () {
    final vLoan = Loan(
      id: 'a',
      name: 'Prêt fictif',
      principalCents: 20000000,
      rateBp: 350,
      months: 240,
      firstPayment: DateTime(2024, 3, 5),
    );
    final vSum = [
      for (var vYear = 2024; vYear <= 2044; vYear++) loanInterestInYear(vLoan, vYear),
    ].fold(0, (pSum, pOne) => pSum + pOne);

    expect(vSum, loanState(vLoan, DateTime(2044, 12, 31)).interestPaidCents);
    expect(loanInterestInYear(vLoan, 2023), 0);
    expect(loanInterestInYear(vLoan, 2025), greaterThan(loanInterestInYear(vLoan, 2026)));
    expect(loanInterestInYear(vLoan, 2024), lessThan(loanInterestInYear(vLoan, 2025)));
  });
}
