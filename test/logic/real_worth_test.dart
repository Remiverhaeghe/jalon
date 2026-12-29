import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/net_worth.dart';
import 'package:jalon/logic/real_worth.dart';

void main() {
  moreTests();
  final vNow = DateTime(2026, 12, 6);
  const vAv = Holding(
    id: 'a',
    name: 'Assurance vie fictive',
    kind: HoldingKind.blocked,
    cents: 2000000,
    place: HoldingPlace.lifeInsurance,
  );

  test('assurance vie de moins de 8 ans : 30 % du gain', () {
    final vWorth = realWorth(
      vAv,
      const HoldingCosts(holdingId: 'a', investedCents: 1500000),
      DateTime(2022, 1, 10),
      vNow,
    );

    expect(vWorth.gainCents, 500000);
    expect(vWorth.taxCents, 150000);
    expect(vWorth.netCents, 1850000);
  });

  test('assurance vie de plus de 8 ans : prélèvements sociaux et 7,5 % après 4 600 €', () {
    final vWorth = realWorth(
      vAv,
      const HoldingCosts(holdingId: 'a', investedCents: 1500000),
      DateTime(2015, 1, 10),
      vNow,
    );

    expect(vWorth.taxCents, 86000 + 3000);
  });

  test('PEA de plus de 5 ans : seulement les prélèvements sociaux ; livret : rien', () {
    const vPea = Holding(
      id: 'p',
      name: 'PEA fictif',
      kind: HoldingKind.blocked,
      cents: 1000000,
      place: HoldingPlace.stocks,
    );
    const vBank = Holding(
      id: 'b',
      name: 'Livret fictif',
      kind: HoldingKind.available,
      cents: 100000,
    );
    const vCosts = HoldingCosts(holdingId: 'p', investedCents: 800000);

    expect(realWorth(vPea, vCosts, DateTime(2018), vNow).taxCents, 34400);
    expect(realWorth(vPea, vCosts, DateTime(2024), vNow).taxCents, 60000);
    expect(
      realWorth(
        vBank,
        const HoldingCosts(holdingId: 'b', investedCents: 50000),
        null,
        vNow,
      ).taxCents,
      0,
    );
  });

  test('sans versements donnés, l\'impôt n\'est pas estimé', () {
    final vWorth = realWorth(vAv, null, null, vNow);

    expect(vWorth.known, isFalse);
    expect(vWorth.taxCents, 0);
    expect(vWorth.profitability, Profitability.unknown);
  });

  test('le feu compare les frais au gain', () {
    Profitability level(int pFeeBp, int pInvested) => realWorth(
      vAv,
      HoldingCosts(holdingId: 'a', investedCents: pInvested, annualFeeBp: pFeeBp),
      DateTime(2024, 12, 6),
      vNow,
    ).profitability;

    expect(level(20, 1000000), Profitability.good);
    expect(level(150, 1800000), Profitability.watch);
    expect(level(150, 1950000), Profitability.bad);
    expect(level(50, 2500000), Profitability.bad);
  });

  test('les placements se rangent par organisme et les coûts survivent à l\'enregistrement', () {
    const vCosts = [
      HoldingCosts(holdingId: 'a', organization: 'Banque fictive', investedCents: 1500000),
    ];
    final vGroups = byOrganization([vAv], vCosts, (_) => DateTime(2022), vNow);

    expect(vGroups.single.name, 'Banque fictive');
    expect(vGroups.single.taxCents, 150000);
    final vBack = costsFromJson(costsToJson(vCosts));
    expect(vBack.single.organization, 'Banque fictive');
    expect(vBack.single.investedCents, 1500000);
    expect(HoldingCosts.fromJson('x'), isNull);
  });

  test('l\'économie d\'un ETF à 0,2 % ne vaut que pour l\'assurance vie et la bourse', () {
    const vFees = HoldingCosts(holdingId: 'a', annualFeeBp: 80);
    const vBank = Holding(
      id: 'b',
      name: 'Livret fictif',
      kind: HoldingKind.available,
      cents: 2000000,
    );

    expect(etfSavingCents(vAv, vFees), 12000);
    expect(etfSavingCents(vAv, const HoldingCosts(holdingId: 'a', annualFeeBp: 20)), 0);
    expect(etfSavingCents(vAv, null), 0);
    expect(etfSavingCents(vBank, vFees), 0);
  });
}

void moreTests() {
  final vNow = DateTime(2026, 12, 6);
  const vAv = Holding(
    id: 'a',
    name: 'Assurance vie fictive',
    kind: HoldingKind.blocked,
    cents: 2000000,
    place: HoldingPlace.lifeInsurance,
  );
  const vCosts = HoldingCosts(holdingId: 'a', investedCents: 1500000, annualFeeBp: 85);

  test('frais en euros par an et rendement moyen', () {
    expect(yearlyFeeCents(vAv, vCosts), 17000);
    expect(yearlyFeeCents(vAv, null), 0);
    final vReturn = annualReturnBp(vAv, vCosts, DateTime(2016, 12, 6), vNow)!;
    expect(vReturn, inInclusiveRange(280, 300));
    expect(annualReturnBp(vAv, vCosts, DateTime(2026, 6), vNow), isNull);
    expect(annualReturnBp(vAv, null, DateTime(2016), vNow), isNull);
  });

  test('un retrait partiel emporte une part du gain au prorata', () {
    final vHalf = partialWithdrawal(vAv, vCosts, DateTime(2022), vNow, 1000000)!;

    expect(vHalf.gainCents, 250000);
    expect(vHalf.taxCents, 75000);
    expect(vHalf.netCents, 925000);
    expect(partialWithdrawal(vAv, vCosts, DateTime(2022), vNow, 3000000), isNull);
    expect(partialWithdrawal(vAv, null, DateTime(2022), vNow, 1000), isNull);
  });
}
