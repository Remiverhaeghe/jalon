import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/loan_debits.dart';
import 'package:jalon/logic/loans.dart';
import 'package:jalon/logic/statement.dart';

StatementLine _line(int pMonth, String pLabel, int pCents) =>
    StatementLine(date: DateTime(2026, pMonth, 5), label: pLabel, cents: pCents);

void main() {
  test('un prélèvement de crédit répété, sans crédit suivi, est repéré', () {
    final vLines = [
      _line(1, 'PRLV ECHEANCE PRET IMMO 0123', -51200),
      _line(2, 'PRLV ECHEANCE PRET IMMO 0124', -51200),
      _line(3, 'PRLV ECHEANCE PRET IMMO 0125', -51200),
      _line(3, 'CARTE SUPERMARCHE EXEMPLE', -4300),
    ];

    final vDebits = unfollowedLoanDebits(vLines, const []);

    expect(vDebits, hasLength(1));
    expect(vDebits.single.monthlyCents, 51200);
    expect(vDebits.single.months, 3);
  });

  test('un seul mois, un libellé sans crédit ou un crédit déjà suivi ne donnent rien', () {
    final vOne = [_line(1, 'ECHEANCE PRET IMMO', -51200)];
    final vOther = [
      _line(1, 'ABONNEMENT MUSIQUE EXEMPLE', -1299),
      _line(2, 'ABONNEMENT MUSIQUE EXEMPLE', -1299),
    ];
    final vLoan = Loan(
      id: 'l1',
      name: 'Prêt exemple',
      principalCents: 10000000,
      rateBp: 200,
      months: 240,
      firstPayment: DateTime(2024, 1, 5),
    );
    final vFollowed = [
      _line(1, 'ECHEANCE PRET IMMO', -vLoan.paymentCents),
      _line(2, 'ECHEANCE PRET IMMO', -vLoan.paymentCents),
    ];

    expect(unfollowedLoanDebits(vOne, const []), isEmpty);
    expect(unfollowedLoanDebits(vOther, const []), isEmpty);
    expect(unfollowedLoanDebits(vFollowed, [vLoan]), isEmpty);
  });

  test('des sommes trop différentes ne font pas une mensualité', () {
    final vLines = [
      _line(1, 'REMBOURSEMENT PRET CONSO', -20000),
      _line(2, 'REMBOURSEMENT PRET CONSO', -35000),
    ];

    expect(unfollowedLoanDebits(vLines, const []), isEmpty);
  });
}
