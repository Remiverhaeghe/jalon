import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/end_of_life.dart';
import 'package:jalon/logic/item.dart';

JalonItem _item(String pId, {DateTime? bought, int? years, bool stopped = false}) => JalonItem(
  id: pId,
  family: DueFamily.warranty,
  name: pId,
  purchased: bought,
  lifeYears: years,
  stopped: stopped,
);

void main() {
  final vNow = DateTime(2026, 12, 19);

  test('la fin de vie est l\'achat plus la durée, sinon rien', () {
    expect(endOfLife(_item('a', bought: DateTime(2020, 3, 1), years: 10)), DateTime(2030, 3, 1));
    expect(endOfLife(_item('a', bought: DateTime(2020, 3, 1))), isNull);
    expect(endOfLife(_item('a', years: 10)), isNull);
    expect(endOfLife(_item('a', bought: DateTime(2020, 3, 1), years: 0)), isNull);
    expect(lifeStage(_item('a'), vNow), isNull);
  });

  test('loin, bientôt, dépassé', () {
    expect(lifeStage(_item('a', bought: DateTime(2020, 12, 19), years: 10), vNow), LifeStage.fine);
    expect(lifeStage(_item('a', bought: DateTime(2017, 12, 19), years: 10), vNow), LifeStage.soon);
    expect(lifeStage(_item('a', bought: DateTime(2016, 12, 19), years: 10), vNow), LifeStage.soon);
    expect(lifeStage(_item('a', bought: DateTime(2016, 12, 18), years: 10), vNow), LifeStage.over);
  });

  test('la liste va du plus dépassé au plus lointain et ignore les arrêtés', () {
    final vList = lifeEntries([
      _item('loin', bought: DateTime(2025, 1, 1), years: 15),
      _item('vieux', bought: DateTime(2010, 1, 1), years: 10),
      _item('arrete', bought: DateTime(2010, 1, 1), years: 10, stopped: true),
      _item('sans'),
    ], vNow);

    expect(vList.map((pEntry) => pEntry.item.id), ['vieux', 'loin']);
    expect(vList.first.stage, LifeStage.over);
  });

  test('la durée de vie est gardée dans le JSON', () {
    final vBack = JalonItem.fromJson(_item('a', bought: DateTime(2020, 3, 1), years: 10).toJson());
    expect(vBack!.lifeYears, 10);
    final vBad = JalonItem.fromJson({
      'id': 'a',
      'family': 'warranty',
      'name': 'a',
      'lifeYears': -3,
    });
    expect(vBad!.lifeYears, isNull);
  });
}
