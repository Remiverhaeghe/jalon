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
}
