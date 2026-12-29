import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/loan_rental.dart';
import 'package:jalon/logic/loans.dart';
import 'package:jalon/logic/rental.dart';

void main() {
  final vLoan = Loan(
    id: 'c1',
    name: 'Crédit fictif',
    principalCents: 10000000,
    rateBp: 300,
    months: 240,
    firstPayment: DateTime(2024, 1, 5),
  );

  test('sans lien, aucune dépense', () {
    expect(loanInterestExpense(vLoan, 2026), isNull);
  });

  test('avec un logement lié, les intérêts de l\'année deviennent une dépense stable', () {
    final vLinked = vLoan.withRentalUnit('u1');
    final vExpense = loanInterestExpense(vLinked, 2026)!;

    expect(vExpense.unitId, 'u1');
    expect(vExpense.kind, RentalExpenseKind.loanInterest);
    expect(vExpense.amountCents, loanInterestInYear(vLinked, 2026));
    expect(vExpense.amountCents, greaterThan(0));
    expect(vExpense.id, 'loan-c1-2026');
    expect(loanInterestExpense(vLinked, 2010), isNull);
  });

  test('le lien survit à l\'enregistrement', () {
    final vBack = Loan.fromJson(vLoan.withRentalUnit('u1').toJson())!;

    expect(vBack.rentalUnitId, 'u1');
    expect(Loan.fromJson(vLoan.toJson())!.rentalUnitId, isEmpty);
  });
}
