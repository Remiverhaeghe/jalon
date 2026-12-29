import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/net_worth.dart';
import 'package:jalon/logic/placement.dart';
import 'package:jalon/logic/wealth_outlook.dart';

Holding _one(String pName, {DateTime? pOpened, HoldingPlace? pPlace}) => Holding(
  id: pName,
  name: pName,
  kind: HoldingKind.available,
  cents: 100,
  place: pPlace,
  openedOn: pOpened,
);

void main() {
  test('sans taux, la valeur est le départ plus les versements', () {
    expect(
      projectedCents(pStartCents: 100000, pMonthlyCents: 10000, pRateBp: 0, pYears: 10),
      100000 + 10000 * 120,
    );
    expect(projectedCents(pStartCents: 100000, pMonthlyCents: 0, pRateBp: 0, pYears: 0), 100000);
  });

  test(
    'avec un taux, la valeur dépasse la somme versée ; un an à 12 % mensuel donne le composé',
    () {
      final vValue = projectedCents(
        pStartCents: 100000,
        pMonthlyCents: 0,
        pRateBp: 1200,
        pYears: 1,
      );

      expect(vValue, 112683);
      expect(
        projectedCents(pStartCents: 0, pMonthlyCents: 10000, pRateBp: 300, pYears: 10),
        greaterThan(1200000),
      );
    },
  );

  test('la projection compare le plan au compte laissé tel quel', () {
    final vPlan = placementPlan(
      pBalanceCents: 1000000,
      pMonthlySpentCents: 100000,
      pHeld: const {},
    );
    final vResult = projection(pPlan: vPlan, pMonthlyCents: 20000);

    expect(vResult.years, 10);
    expect(vResult.onAccountCents, 1000000 + 20000 * 120);
    expect(vResult.withPlanCents, greaterThan(vResult.onAccountCents));
    final vNone = projection(
      pPlan: placementPlan(pBalanceCents: 100, pMonthlySpentCents: 100, pHeld: const {}),
      pMonthlyCents: 0,
    );
    expect(vNone.withPlanCents, vNone.onAccountCents);
  });

  test('la précaution se compte en mois entiers, avec trois seuils', () {
    expect(precaution(100, 0), isNull);
    expect(precaution(-5, 100)!.months, 0);
    expect(precaution(299, 100)!.level, PrecautionLevel.bad);
    expect(precaution(300, 100)!.level, PrecautionLevel.watch);
    expect(precaution(599, 100)!.level, PrecautionLevel.watch);
    expect(precaution(600, 100)!.level, PrecautionLevel.good);
    expect(precaution(650, 100)!.months, 6);
  });

  test('un placement à plafond est presque plein à 90 % et plein au plafond', () {
    final vAlerts = ceilingAlerts(const {
      SavingsProduct.livretA: 2295000,
      SavingsProduct.ldds: 1100000,
      SavingsProduct.lep: 500000,
      SavingsProduct.pel: 0,
    }, defaultRates);

    expect(vAlerts, [
      (product: SavingsProduct.livretA, state: CeilingState.full),
      (product: SavingsProduct.ldds, state: CeilingState.almost),
    ]);
  });

  test('les huit ans d\'une assurance vie et les cinq ans d\'un PEA, seulement à portée', () {
    final vNow = DateTime(2026, 12, 28);
    final vResult = holdingMilestones([
      _one('Assurance vie', pOpened: DateTime(2019, 2, 10)),
      _one('PEA test', pOpened: DateTime(2022, 1, 15)),
      _one('PEA lointain', pOpened: DateTime(2024, 1, 15)),
      _one('PEA ancien', pOpened: DateTime(2015, 1, 15)),
      _one('Compte', pOpened: DateTime(2019, 2, 10)),
      _one('Assurance vie sans date'),
    ], vNow);

    expect(vResult.map((pOne) => pOne.holding.name), ['PEA test', 'Assurance vie']);
    expect(vResult.first.date, DateTime(2027, 1, 15));
    expect(vResult.first.reached, isFalse);
    expect(vResult.last.date, DateTime(2027, 2, 10));
    expect(vResult.first.kind, MilestoneKind.peaFiveYears);
  });

  test('une date clé dépassée depuis moins d\'un an reste signalée, atteinte', () {
    final vResult = holdingMilestones([
      _one('Assurance vie', pOpened: DateTime(2018, 6, 1)),
    ], DateTime(2026, 12, 28));

    expect(vResult.single.reached, isTrue);
  });
}
