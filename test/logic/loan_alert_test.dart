import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/loan_alert.dart';
import 'package:jalon/logic/loans.dart';

Loan _loan(int pRateBp, {int pMonths = 240, int pInsurance = 0}) => Loan(
  id: 'c',
  name: 'Crédit fictif',
  principalCents: 20000000,
  rateBp: pRateBp,
  months: pMonths,
  firstPayment: DateTime(2024, 1, 5),
  insuranceCents: pInsurance,
);

void main() {
  final vNow = DateTime(2026, 12, 6);

  test('un taux nettement au-dessus du marché déclenche l\'alerte avec un gain positif', () {
    final vAlert = refinanceAlert(_loan(550), vNow)!;

    expect(vAlert.gainCents, greaterThan(0));
    expect(vAlert.newPaymentCents, greaterThan(0));
  });

  test('pas d\'alerte pour un taux proche du marché, un crédit presque fini ou un gain nul', () {
    expect(refinanceAlert(_loan(400), vNow), isNull);
    expect(refinanceAlert(_loan(550, pMonths: 48), vNow), isNull);
  });

  test('le coût de l\'année réunit les intérêts et l\'assurance répartie sur la durée', () {
    final vCost = loansYearCost([_loan(300, pInsurance: 2400000)], 2026);

    expect(vCost.interestCents, loanInterestInYear(_loan(300), 2026));
    expect(vCost.insuranceCents, 120000);
    expect(loansYearCost([_loan(300, pInsurance: 2400000)], 2010).insuranceCents, 0);
  });
}
