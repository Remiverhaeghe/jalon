import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/placement.dart';

void main() {
  test('le plan garde deux mois de dépenses et place le reste du meilleur taux au moins bon', () {
    final vPlan = placementPlan(
      pBalanceCents: 1000000,
      pMonthlySpentCents: 200000,
      pHeld: const {},
    );

    expect(vPlan.keepCents, 400000);
    expect(vPlan.idleCents, 600000);
    expect(vPlan.lines.map((pLine) => pLine.product), [SavingsProduct.livretA]);
    expect(vPlan.lines.single.putCents, 600000);
    expect(vPlan.lines.single.yearlyGainCents, 10200);
    expect(vPlan.yearlyGainCents, 10200);
    expect(vPlan.leftCents, 0);
  });

  test(
    'le LEP passe en premier quand on y a droit, et les plafonds se déduisent de ce qui y est',
    () {
      final vPlan = placementPlan(
        pBalanceCents: 5000000,
        pMonthlySpentCents: 0,
        pHeld: const {SavingsProduct.lep: 400000},
        pLepEligible: true,
      );

      expect(vPlan.lines.first.product, SavingsProduct.lep);
      expect(vPlan.lines.first.putCents, 600000);
      expect(vPlan.lines[1].product, SavingsProduct.livretA);
      expect(vPlan.lines[1].putCents, 2295000);
      expect(vPlan.lines[2].product, SavingsProduct.ldds);
      expect(vPlan.leftCents, 5000000 - 600000 - 2295000 - 1200000);
    },
  );

  test('le long terme n\'est proposé que sur demande, l\'assurance vie sans plafond', () {
    final vShort = placementPlan(pBalanceCents: 9000000, pMonthlySpentCents: 0, pHeld: const {});
    final vLong = placementPlan(
      pBalanceCents: 9000000,
      pMonthlySpentCents: 0,
      pHeld: const {},
      pLongTerm: true,
    );

    expect(vShort.leftCents, greaterThan(0));
    expect(vLong.lines.map((pLine) => pLine.product), contains(SavingsProduct.lifeInsurance));
    expect(vLong.leftCents, 0);
  });

  test('un solde négatif ou couvert par la réserve ne place rien', () {
    expect(
      placementPlan(pBalanceCents: -500, pMonthlySpentCents: 100, pHeld: const {}).lines,
      isEmpty,
    );
    final vSmall = placementPlan(
      pBalanceCents: 100000,
      pMonthlySpentCents: 100000,
      pHeld: const {},
    );

    expect(vSmall.idleCents, 0);
    expect(vSmall.keepCents, 100000);
  });

  test('un compte se reconnaît à son nom, un intérêt se compose d\'année en année', () {
    expect(productOfName('Livret A Fictif'), SavingsProduct.livretA);
    expect(productOfName('LDDS'), SavingsProduct.ldds);
    expect(productOfName('LEP'), SavingsProduct.lep);
    expect(productOfName('PEL'), SavingsProduct.pel);
    expect(productOfName('Assurance vie'), SavingsProduct.lifeInsurance);
    expect(productOfName('Compte courant'), isNull);
    expect(compoundedCents(100000, 200, 2), 104040);
    expect(compoundedCents(100000, 200, 0), 100000);
  });
}
