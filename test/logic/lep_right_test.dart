import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/lep_right.dart';

void main() {
  test('le plafond suit la table puis les majorations', () {
    expect(lepCeilingCents(1), 2302800);
    expect(lepCeilingCents(0.5), 2302800);
    expect(lepCeilingCents(1.5), 2917700);
    expect(lepCeilingCents(2), 3532600);
    expect(lepCeilingCents(3), 4762400);
    expect(lepCeilingCents(3.25), 5069900);
    expect(lepCeilingCents(3.5), 5377300);
    expect(lepCeilingCents(4), 5992200);
  });

  test('le droit se déduit du revenu et des parts', () {
    expect(lepRightOf(pIncomeCents: 2000000, pParts: 1), LepRight.yes);
    expect(lepRightOf(pIncomeCents: 2302800, pParts: 1), LepRight.yes);
    expect(lepRightOf(pIncomeCents: 2302900, pParts: 1), LepRight.no);
    expect(lepRightOf(pIncomeCents: 3000000, pParts: 2), LepRight.yes);
  });

  test('sans revenu ou sans parts lus, le droit est inconnu', () {
    expect(lepRightOf(pIncomeCents: 0, pParts: 1), LepRight.unknown);
    expect(lepRightOf(pIncomeCents: 2000000, pParts: 0), LepRight.unknown);
  });
}
