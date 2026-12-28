import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/diversification.dart';
import 'package:jalon/logic/net_worth.dart';

Holding _one(String pName, int pCents, {HoldingPlace? pPlace}) =>
    Holding(id: pName, name: pName, kind: HoldingKind.available, cents: pCents, place: pPlace);

void main() {
  test('rien de suivi ou rien de positif : pas de répartition', () {
    expect(diversification(const []), isNull);
    expect(diversification([_one('Compte', -500)]), isNull);
  });

  test('tout au même endroit : feu rouge et une seule part à 100 %', () {
    final vResult = diversification([_one('Compte', 100000)])!;

    expect(vResult.light, DiversityLight.bad);
    expect(vResult.shares.single.percent, 100);
    expect(vResult.biggest.place, HoldingPlace.bank);
  });

  test('plus de la moitié mais pas les trois quarts : à regarder', () {
    final vResult = diversification([
      _one('Compte', 60000),
      _one('Assurance vie', 40000),
    ])!;

    expect(vResult.light, DiversityLight.watch);
    expect(vResult.shares.map((pOne) => pOne.percent), [60, 40]);
    expect(vResult.shares.first.place, HoldingPlace.bank);
  });

  test('réparti sur trois lieux : en ordre, les parts du plus gros au plus petit', () {
    final vResult = diversification([
      _one('Compte', 30000),
      _one('Assurance vie', 40000),
      _one('PEA', 30000),
    ])!;

    expect(vResult.light, DiversityLight.good);
    expect(vResult.biggest.place, HoldingPlace.lifeInsurance);
    expect(vResult.shares.map((pOne) => pOne.percent), [40, 30, 30]);
  });

  test('exactement la moitié ou les trois quarts ne dépassent pas le seuil', () {
    expect(
      diversification([_one('Compte', 50000), _one('Assurance vie', 50000)])!.light,
      DiversityLight.good,
    );
    expect(
      diversification([_one('Compte', 75000), _one('Assurance vie', 25000)])!.light,
      DiversityLight.watch,
    );
  });
}
