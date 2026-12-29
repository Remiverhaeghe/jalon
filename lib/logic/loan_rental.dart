import 'loans.dart';
import 'rental.dart';

/// La dépense « intérêts d'emprunt » d'un logement pour l'année [pYear], d'après le crédit [pLoan]
/// qui lui est lié. Son identifiant est stable : la reprendre deux fois remplace la même ligne.
/// Null sans lien ou sans intérêts cette année-là.
RentalExpense? loanInterestExpense(Loan pLoan, int pYear) {
  final vCents = loanInterestInYear(pLoan, pYear);
  if (pLoan.rentalUnitId.isEmpty || vCents <= 0) {
    return null;
  }

  return RentalExpense(
    id: 'loan-${pLoan.id}-$pYear',
    unitId: pLoan.rentalUnitId,
    kind: RentalExpenseKind.loanInterest,
    amountCents: vCents,
    paidOn: DateTime(pYear, 12, 31),
    label: pLoan.name,
  );
}
