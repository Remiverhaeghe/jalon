import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/filter.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/money.dart';
import 'package:jalon/logic/recap.dart';

JalonItem _sub(String pId, int pCents, String pGroup) => JalonItem(
  id: pId,
  family: DueFamily.subscription,
  name: 'Assurance $pId',
  group: pGroup,
  amountCents: pCents,
  period: BillingPeriod.monthly,
  renewal: DateTime(2026, 12, 20),
);

void main() {
  final vNow = DateTime(2026, 12, 6);
  final vUpkeep = JalonItem(
    id: 'v',
    family: DueFamily.upkeep,
    name: 'Vidange',
    group: 'Voiture',
    everyMonths: 12,
    history: [DoneEntry(date: DateTime(2026, 1, 10), costCents: 12000)],
  );
  final vItems = [
    _sub('auto', 5000, 'Voiture'),
    _sub('maison', 2000, 'Maison'),
    _sub('libre', 900, ''),
    vUpkeep,
  ];

  test('le groupe se range et se relit, vide quand il est absent', () {
    final vBack = JalonItem.fromJson(vItems.first.toJson())!;

    expect(vBack.group, 'Voiture');
    expect(JalonItem.fromJson(vItems[2].toJson())!.group, '');
    expect(vItems[2].toJson().containsKey('group'), isFalse);
    expect(vItems.first.copyWith(stopped: true).group, 'Voiture');
  });

  test('coût d\'une année par groupe, du plus cher au moins cher', () {
    final vByGroup = yearlyByGroup(vItems, pNow: vNow);

    expect(vByGroup.keys.toList(), ['Voiture', 'Maison']);
    expect(vByGroup['Voiture'], 5000 * 12 + 12000);
    expect(vByGroup['Maison'], 24000);
  });

  test('la recherche trouve aussi par groupe', () {
    expect(matchesFilter(vItems[1], pQuery: 'maison'), isTrue);
    expect(matchesFilter(vItems[2], pQuery: 'maison'), isFalse);
  });

  test('le récapitulatif porte les groupes', () {
    expect(buildRecap(vItems, vNow).byGroup.keys, ['Voiture', 'Maison']);
  });
}
