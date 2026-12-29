import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/holdings_stale.dart';
import 'package:jalon/logic/net_worth.dart';

Holding _one(String pId, DateTime? pOn) =>
    Holding(id: pId, name: pId, kind: HoldingKind.available, cents: 100, updatedOn: pOn);

void main() {
  final vNow = DateTime(2026, 12, 28);

  test('une valeur de plus d\'un trimestre ou jamais datée est à mettre à jour', () {
    final vResult = staleHoldings([
      _one('récent', DateTime(2026, 12, 1)),
      _one('limite', DateTime(2026, 9, 29)),
      _one('ancien', DateTime(2026, 9, 28)),
      _one('sans date', null),
    ], vNow);

    expect(vResult.map((pOne) => pOne.id), ['ancien', 'sans date']);
  });

  test('la date se garde dans le JSON, jour seul, et se relit', () {
    final vBack = holdingsFromJson(holdingsToJson([_one('a', DateTime(2026, 5, 7, 14))])).single;

    expect(vBack.updatedOn, DateTime(2026, 5, 7));
    expect(holdingsFromJson(holdingsToJson([_one('b', null)])).single.updatedOn, isNull);
    expect(_one('c', null).stamped(DateTime(2026, 1, 2, 9)).updatedOn, DateTime(2026, 1, 2));
  });

  test('la clause bénéficiaire d\'une assurance vie se relit chaque année', () {
    Holding life(String pId, DateTime? pChecked) => Holding(
      id: pId,
      name: 'Assurance vie $pId',
      kind: HoldingKind.blocked,
      cents: 100,
      beneficiaryOn: pChecked,
    );
    final vNow = DateTime(2026, 12, 28);
    final vResult = beneficiaryDue([
      life('récent', DateTime(2026, 6, 1)),
      life('limite', DateTime(2025, 12, 28)),
      life('ancien', DateTime(2025, 12, 27)),
      life('jamais', null),
      _one('Compte', null),
    ], vNow);

    expect(vResult.map((pOne) => pOne.id), ['ancien', 'jamais']);
    final vDone = vResult.first.beneficiaryChecked(DateTime(2026, 12, 28, 10));
    expect(vDone.beneficiaryOn, DateTime(2026, 12, 28));
    expect(holdingsFromJson(holdingsToJson([vDone])).single.beneficiaryOn, DateTime(2026, 12, 28));
    expect(beneficiaryDue([vDone], vNow), isEmpty);
  });
}
