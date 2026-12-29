import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/loans.dart';
import 'package:jalon/logic/net_worth.dart';
import 'package:jalon/logic/real_worth.dart';
import 'package:jalon/logic/year_costs.dart';

void main() {
  test('le coût de l\'année réunit crédits, frais de gestion et frais bancaires', () {
    final vLoan = Loan(
      id: 'c',
      name: 'Crédit fictif',
      principalCents: 20000000,
      rateBp: 300,
      months: 240,
      firstPayment: DateTime(2024, 1, 5),
      insuranceCents: 2400000,
    );
    const vHolding = Holding(
      id: 'a',
      name: 'Assurance vie fictive',
      kind: HoldingKind.blocked,
      cents: 1000000,
    );
    final vCosts = yearCosts(
      pLoans: [vLoan],
      pHoldings: [vHolding],
      pCosts: [const HoldingCosts(holdingId: 'a', annualFeeBp: 80)],
      pBankCents: 12000,
      pYear: 2026,
    );

    expect(vCosts.loanInterestCents, loanInterestInYear(vLoan, 2026));
    expect(vCosts.loanInsuranceCents, 120000);
    expect(vCosts.investmentCents, 8000);
    expect(vCosts.bankCents, 12000);
    expect(vCosts.loansCents, vCosts.loanInterestCents + 120000);
    expect(vCosts.totalCents, vCosts.loansCents + 8000 + 12000);
  });

  test('sans rien, le coût est nul', () {
    final vCosts = yearCosts(
      pLoans: const [],
      pHoldings: const [],
      pCosts: const [],
      pBankCents: 0,
      pYear: 2026,
    );

    expect(vCosts.totalCents, 0);
  });
}
