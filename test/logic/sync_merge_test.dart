import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/sync_merge.dart';

import '../support/fakes.dart';

JalonItem _at(String pId, String pName, DateTime? pWhen) =>
    sampleSubscription(pId: pId, pName: pName).copyWith(updatedAt: pWhen);

void main() {
  final vOld = DateTime.utc(2026, 12, 1, 8);
  final vNew = DateTime.utc(2026, 12, 2, 9);

  test('le plus récent gagne, le local reste à égalité', () {
    final vResult = mergeItems(
      [_at('a', 'local récent', vNew), _at('b', 'local ancien', vOld), _at('c', 'égal', vOld)],
      [_at('a', 'distant ancien', vOld), _at('b', 'distant récent', vNew), _at('c', 'autre', vOld)],
    );

    expect(vResult.items.map((v) => v.name), ['local récent', 'distant récent', 'égal']);
    expect(vResult.updated, 1);
    expect(vResult.added, 0);
    expect(vResult.changedLocal, isTrue);
  });

  test('sans date, un élément est le plus ancien ; les nouveautés viennent à la fin', () {
    final vResult = mergeItems(
      [_at('a', 'sans date', null), _at('b', 'daté', vOld)],
      [_at('a', 'daté', vOld), _at('b', 'sans date', null), _at('z', 'nouveau', null)],
    );

    expect(vResult.items.map((v) => v.id), ['a', 'b', 'z']);
    expect(vResult.items.first.name, 'daté');
    expect(vResult.items[1].name, 'daté');
    expect(vResult.added, 1);
    expect(vResult.updated, 1);
  });

  test('rien de différent : rien ne change', () {
    final vSame = [_at('a', 'x', vOld)];

    expect(mergeItems(vSame, vSame).changedLocal, isFalse);
    expect(mergeItems(const [], const []).items, isEmpty);
  });

  test('la date d\'enregistrement fait un aller-retour en JSON', () {
    final vBack = JalonItem.fromJson(_at('a', 'x', vNew).toJson())!;
    expect(vBack.updatedAt, vNew);
    expect(JalonItem.fromJson(_at('a', 'x', null).toJson())!.updatedAt, isNull);
  });
}
