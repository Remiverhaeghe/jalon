import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/market_savings.dart';
import 'package:jalon/logic/money_overview.dart';
import 'package:jalon/logic/net_worth.dart';

void main() {
  final vNow = DateTime(2027, 1, 2);

  Holding one(String pId, String pName, int pCents, {DateTime? pOn, HoldingPlace? pPlace}) =>
      Holding(
        id: pId,
        name: pName,
        kind: HoldingKind.blocked,
        cents: pCents,
        place: pPlace,
        updatedOn: pOn,
      );

  test('seuls la bourse et l\'épargne salariale comptent, avec leurs totaux', () {
    final vResult = marketSavings([
      one('a', 'PEE exemple', 200000, pOn: DateTime(2026, 12, 20)),
      one('b', 'PEA exemple', 300000, pOn: DateTime(2026, 12, 28)),
      one('c', 'Livret exemple', 900000),
      one('d', 'Assurance vie exemple', 500000),
    ], vNow);

    expect(vResult.products.length, 2);
    expect(vResult.employeeCents, 200000);
    expect(vResult.stocksCents, 300000);
    expect(vResult.totalCents, 500000);
    expect(vResult.light, MoneyLight.good);
    expect(vResult.isEmpty, isFalse);
  });

  test('le feu suit l\'âge de la valeur : vert, orange, rouge, et orange sans date', () {
    MarketProduct at(DateTime? pOn) =>
        marketSavings([one('a', 'PEA exemple', 1000, pOn: pOn)], vNow).products.single;

    expect(at(DateTime(2026, 10, 2)).light, MoneyLight.good);
    expect(at(DateTime(2026, 10, 1)).light, MoneyLight.watch);
    expect(at(DateTime(2026, 7, 3)).light, MoneyLight.watch);
    expect(at(DateTime(2026, 7, 2)).light, MoneyLight.bad);
    expect(at(null).light, MoneyLight.watch);
    expect(at(null).daysOld, isNull);
  });

  test('le pire feu l\'emporte et le plus en retard passe en premier', () {
    final vResult = marketSavings([
      one('a', 'PEE exemple', 100, pOn: DateTime(2026, 12, 30)),
      one('b', 'PER exemple', 900, pOn: DateTime(2026, 3, 1)),
      one('c', 'CTO exemple', 500, pOn: DateTime(2026, 9, 1)),
      one('d', 'ETF exemple', 700, pOn: DateTime(2026, 9, 1)),
    ], vNow);

    expect(vResult.light, MoneyLight.bad);
    expect(vResult.products.map((pOne) => pOne.holding.id), ['b', 'd', 'c', 'a']);
  });

  test('sans produit, rien à montrer et le feu reste vert', () {
    final vResult = marketSavings([one('a', 'Livret exemple', 100)], vNow);

    expect(vResult.isEmpty, isTrue);
    expect(vResult.totalCents, 0);
    expect(vResult.light, MoneyLight.good);
  });

  test('le lieu choisi à la saisie l\'emporte sur le nom', () {
    final vResult = marketSavings([
      one('a', 'Mon placement', 100, pPlace: HoldingPlace.stocks, pOn: DateTime(2026, 12, 30)),
    ], vNow);

    expect(vResult.stocksCents, 100);
  });
}
