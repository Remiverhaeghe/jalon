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

  test('une suppression retire l\'élément partout, sauf s\'il a été enregistré après', () {
    final vResult = mergeItems(
      [
        _at('a', 'supprimé ailleurs', vOld),
        _at('b', 'refait ensuite', vNew),
        _at('c', 'reste', vOld),
      ],
      [_at('d', 'supprimé ici', vOld), _at('e', 'inconnu', null)],
      pLocalDeleted: {'d': vNew},
      pRemoteDeleted: {'a': vNew, 'b': vOld, 'zz': vOld},
    );

    expect(vResult.items.map((v) => v.id), ['b', 'c', 'e']);
    expect(vResult.removed, 1);
    expect(vResult.added, 1);
    expect(vResult.deleted.keys.toSet(), {'a', 'b', 'd', 'zz'});
  });

  test('la plus récente des deux suppressions est gardée', () {
    final vResult = mergeItems(
      const [],
      const [],
      pLocalDeleted: {'a': vOld},
      pRemoteDeleted: {'a': vNew},
    );

    expect(vResult.deleted['a'], vNew);
    expect(vResult.changedLocal, isFalse);
  });

  test('les suppressions se rangent en JSON et les vieilles s\'oublient', () {
    final vNow = DateTime.utc(2027, 6, 1);
    final vBack = deletedFromJson(deletedToJson({'a': vOld, 'b': DateTime.utc(2027, 5, 1)}));
    expect(vBack, {'a': vOld, 'b': DateTime.utc(2027, 5, 1)});
    expect(pruneDeleted(vBack, vNow).keys, ['b']);
    expect(deletedFromJson('rien'), isEmpty);
    expect(deletedFromJson({'a': 3, 'b': 'pas une date', 'c': '2026-12-01T00:00:00Z'}).keys, ['c']);
  });
}
