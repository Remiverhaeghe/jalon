import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/net_worth.dart';

void main() {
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
