import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/advances.dart';

Advance _one(String pId, String pWho, int pCents, {int pRepaid = 0, DateTime? pDate}) => Advance(
  id: pId,
  who: pWho,
  label: 'Test',
  cents: pCents,
  date: pDate ?? DateTime(2026, 12, 1),
  repaidCents: pRepaid,
);

void main() {
  final vNow = DateTime(2026, 12, 20);

  test('le reste à rendre se calcule sur la valeur absolue et ne descend pas sous zéro', () {
    expect(_one('a', 'Test A', 10000, pRepaid: 4000).remainingCents, 6000);
    expect(_one('b', 'Test B', -10000, pRepaid: 4000).remainingCents, 6000);
    expect(_one('c', 'Test C', 10000, pRepaid: 12000).remainingCents, 0);
    expect(_one('c', 'Test C', 10000, pRepaid: 10000).settled, isTrue);
  });

  test('le sens suit le signe', () {
    expect(_one('a', 'Test A', 100).owedToMe, isTrue);
    expect(_one('a', 'Test A', -100).owedToMe, isFalse);
  });

  test('en retard après soixante jours sans être rendue', () {
    final vOld = _one('a', 'Test A', 10000, pDate: DateTime(2026, 10, 1));

    expect(vOld.ageDays(vNow), 80);
    expect(isLate(vOld, vNow), isTrue);
    expect(isLate(vOld.copyWith(repaidCents: 10000), vNow), isFalse);
    expect(isLate(_one('b', 'Test B', 10000), vNow), isFalse);
  });

  test('le bilan sépare ce qu\'on me doit et ce que je dois', () {
    final vBalance = advanceBalance([
      _one('a', 'Test A', 10000, pRepaid: 2500),
      _one('b', 'Test B', -4000),
      _one('c', 'Test C', 5000, pDate: DateTime(2026, 9, 1)),
    ], vNow);

    expect(vBalance.owedToMeCents, 12500);
    expect(vBalance.iOweCents, 4000);
    expect(vBalance.netCents, 8500);
    expect(vBalance.late, 1);
  });

  test('le solde par personne regroupe les avances et écarte les comptes à zéro', () {
    final vList = balanceByPerson([
      _one('a', 'Test A', 10000),
      _one('b', 'Test A', -4000),
      _one('c', 'Test B', 3000),
      _one('d', 'Test B', -3000),
      _one('e', 'Test C', -20000),
    ]);

    expect(vList, [('Test C', -20000), ('Test A', 6000)]);
  });

  test('la moitié d\'une dépense à deux est arrondie au centime supérieur', () {
    expect(halfShareCents(10000), 5000);
    expect(halfShareCents(1001), 501);
    expect(halfShareCents(-1001), 501);
  });

  test('JSON : aller-retour, entrées abîmées écartées', () {
    final vOne = _one('a', 'Test A', -10000, pRepaid: 500);
    final vBack = advancesFromJson(advancesToJson([vOne])).single;

    expect(vBack.cents, -10000);
    expect(vBack.repaidCents, 500);
    expect(vBack.date, DateTime(2026, 12, 1));
    expect(advancesFromJson('x'), isEmpty);
    expect(Advance.fromJson({'id': 'a', 'who': 'x', 'cents': 0, 'date': '2026-12-01'}), isNull);
    expect(Advance.fromJson(1), isNull);
  });
}
