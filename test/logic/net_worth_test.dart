import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/net_worth.dart';

void main() {
  test('la part de l\'objectif atteinte reste entre 0 et 1', () {
    expect(goalProgress(250, 1000), 0.25);
    expect(goalProgress(2000, 1000), 1);
    expect(goalProgress(-5, 1000), 0);
    expect(goalProgress(500, 0), 0);
  });

  historyTests();
  const vAll = [
    Holding(id: 'a', name: 'Compte test', kind: HoldingKind.available, cents: 300000),
    Holding(id: 'b', name: 'Livret test', kind: HoldingKind.available, cents: 100000),
    Holding(id: 'c', name: 'Placement test', kind: HoldingKind.blocked, cents: 600000),
  ];

  test('le patrimoine sépare disponible et bloqué, puis déduit les crédits', () {
    final vWorth = netWorthOf(vAll, pDebtCents: 250000);

    expect(vWorth.availableCents, 400000);
    expect(vWorth.blockedCents, 600000);
    expect(vWorth.totalCents, 1000000);
    expect(vWorth.netCents, 750000);
    expect(vWorth.availableShare, 0.4);
  });

  test('sans compte, tout vaut zéro et la part aussi', () {
    final vWorth = netWorthOf(const [], pDebtCents: 1000);

    expect(vWorth.totalCents, 0);
    expect(vWorth.netCents, -1000);
    expect(vWorth.availableShare, 0);
  });

  test('un compte se range en JSON et se relit, un JSON abîmé est écarté', () {
    final vBack = holdingsFromJson(holdingsToJson(vAll));

    expect(vBack.length, 3);
    expect(vBack.last.kind, HoldingKind.blocked);
    expect(vBack.first.ownerId, '');
    expect(
      holdingsFromJson([
        {'id': 'x', 'name': 'Un', 'cents': 5, 'owner': 'p1'},
        {'id': 1},
        'oups',
      ]).single.ownerId,
      'p1',
    );
    expect(holdingsFromJson(null), isEmpty);
  });
}

void historyTests() {
  group('courbe du patrimoine', () {
    test('un seul point par mois, trié, et les plus anciens sont écartés', () {
      var vHistory = <NetWorthPoint>[];
      vHistory = recordNetWorth(vHistory, DateTime(2026, 11, 20), 100);
      vHistory = recordNetWorth(vHistory, DateTime(2026, 10, 3), 90);
      vHistory = recordNetWorth(vHistory, DateTime(2026, 11, 28), 120);

      expect(vHistory.map((pOne) => pOne.netCents), [90, 120]);

      for (var vIndex = 0; vIndex < 30; vIndex++) {
        vHistory = recordNetWorth(vHistory, DateTime(2024, 1 + vIndex), vIndex);
      }
      expect(vHistory.length, netWorthHistoryMonths);
    });

    test('un point se range en JSON, un point abîmé est écarté', () {
      final vBack = netWorthHistoryFromJson(
        netWorthHistoryToJson([NetWorthPoint(month: DateTime(2026, 12), netCents: 5)]),
      );

      expect(vBack.single.month, DateTime(2026, 12));
      expect(vBack.single.netCents, 5);
      expect(
        netWorthHistoryFromJson([
          {'m': '2026-13', 'n': 1},
          {'m': 'x'},
          3,
        ]),
        isEmpty,
      );
      expect(netWorthHistoryFromJson(null), isEmpty);
    });
  });

  test('l\'argent à rendre à un proche est retiré du patrimoine net', () {
    final vWorth = netWorthOf(
      const [Holding(id: 'a', name: 'Compte test', kind: HoldingKind.available, cents: 100000)],
      pDebtCents: 20000,
      pHeldCents: 30000,
    );

    expect(vWorth.totalCents, 100000);
    expect(vWorth.heldCents, 30000);
    expect(vWorth.netCents, 50000);
  });

  Holding hold(String pName, int pCents, {HoldingPlace? pPlace}) =>
      Holding(id: pName, name: pName, kind: HoldingKind.available, cents: pCents, place: pPlace);

  test('le lieu d\'un compte se lit à son nom, la banque par défaut', () {
    expect(placeOf(hold('Assurance vie Fictive', 1)), HoldingPlace.lifeInsurance);
    expect(placeOf(hold('Assurance-vie', 1)), HoldingPlace.lifeInsurance);
    expect(placeOf(hold('PEA Fictif', 1)), HoldingPlace.stocks);
    expect(placeOf(hold('Compte-titres', 1)), HoldingPlace.stocks);
    expect(placeOf(hold('PERCO entreprise', 1)), HoldingPlace.employeeSavings);
    expect(placeOf(hold('PEI', 1)), HoldingPlace.employeeSavings);
    expect(placeOf(hold('Livret A', 1)), HoldingPlace.bank);
  });

  test('le lieu choisi à la saisie l\'emporte sur le nom et survit à la sauvegarde', () {
    final vChosen = hold('Livret A', 1, pPlace: HoldingPlace.stocks);

    expect(placeOf(vChosen), HoldingPlace.stocks);
    final vBack = holdingsFromJson(holdingsToJson([vChosen])).single;
    expect(vBack.place, HoldingPlace.stocks);
    expect(holdingsFromJson(holdingsToJson([hold('PEA', 1)])).single.place, isNull);
  });

  test('les totaux par lieu suivent l\'ordre fixe et taisent les lieux vides', () {
    final vTotals = placeTotals([
      hold('PEA', 500),
      hold('Compte courant', 100),
      hold('Livret A', 200),
    ]);

    expect(vTotals.map((pOne) => pOne.place), [HoldingPlace.bank, HoldingPlace.stocks]);
    expect(vTotals.first.cents, 300);
    expect(vTotals.first.count, 2);
    expect(placeTotals(const []), isEmpty);
  });
}
