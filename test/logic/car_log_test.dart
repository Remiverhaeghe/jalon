import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/car_log.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';

JalonItem upkeep(String pId, String pName, String pGroup, List<DoneEntry> pHistory) => JalonItem(
  id: pId,
  family: DueFamily.upkeep,
  name: pName,
  group: pGroup,
  everyMonths: 12,
  history: pHistory,
);

void main() {
  final vItems = [
    upkeep('a', 'Vidange test', 'Voiture test', [
      DoneEntry(date: DateTime(2025, 3, 1), costCents: 12000, km: 80000),
      DoneEntry(date: DateTime(2026, 3, 1), costCents: 13000, km: 95000),
    ]),
    upkeep('b', 'Pneus test', 'Voiture test', [DoneEntry(date: DateTime(2025, 10, 5))]),
    upkeep('c', 'Chaudière test', 'Maison test', [DoneEntry(date: DateTime(2026, 1, 5))]),
    const JalonItem(id: 'd', family: DueFamily.subscription, name: 'Sans groupe test'),
  ];

  test('le carnet d\'un groupe va du plus récent au plus ancien, avec coût et kilomètres', () {
    final vLog = maintenanceLog(vItems, 'Voiture test');

    expect(vLog.entries.map((pEntry) => pEntry.itemName), [
      'Vidange test',
      'Pneus test',
      'Vidange test',
    ]);
    expect(vLog.totalCents, 25000);
    expect(vLog.kmSpan, 15000);
  });

  test('un seul relevé de kilomètres ne donne pas de distance', () {
    expect(maintenanceLog(vItems, 'Maison test').kmSpan, isNull);
    expect(maintenanceLog(vItems, 'Inconnu').entries, isEmpty);
  });

  test('seuls les groupes qui ont un entretien sont proposés', () {
    expect(groupsWithUpkeep(vItems), ['Maison test', 'Voiture test']);
  });
}
