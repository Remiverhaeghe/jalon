/// Ce que l'argent coûte sur une année : crédits (intérêts et assurance), frais de gestion des
/// placements et frais bancaires. Tout en centimes.
library;

import 'loan_alert.dart';
import 'loans.dart';
import 'net_worth.dart';
import 'real_worth.dart';

typedef YearCosts = ({
  int loanInterestCents,
  int loanInsuranceCents,
  int investmentCents,
  int bankCents,
});

extension YearCostsTotal on YearCosts {
  int get totalCents => loanInterestCents + loanInsuranceCents + investmentCents + bankCents;

  /// Les trois grandes parts : crédits, placements, banque.
  int get loansCents => loanInterestCents + loanInsuranceCents;
}

/// Les coûts de l'année [pYear] : intérêts et assurance des crédits [pLoans], frais de gestion d'un an
/// des [pHoldings] d'après [pCosts], et [pBankCents] de frais bancaires (déjà ramenés à l'année).
YearCosts yearCosts({
  required Iterable<Loan> pLoans,
  required Iterable<Holding> pHoldings,
  required Iterable<HoldingCosts> pCosts,
  required int pBankCents,
  required int pYear,
}) {
  final vLoans = loansYearCost(pLoans, pYear);
  final vById = {for (final vOne in pCosts) vOne.holdingId: vOne};
  final vInvest = pHoldings.fold(
    0,
    (pSum, pHolding) => pSum + yearlyFeeCents(pHolding, vById[pHolding.id]),
  );

  return (
    loanInterestCents: vLoans.interestCents,
    loanInsuranceCents: vLoans.insuranceCents,
    investmentCents: vInvest,
    bankCents: pBankCents,
  );
}
