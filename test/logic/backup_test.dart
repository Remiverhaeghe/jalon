import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/backup.dart';

import '../support/fakes.dart';

void main() {
  test('une sauvegarde se relit à l\'identique, tous types d\'éléments confondus', () {
    final vItems = [
      sampleSubscription(pNoticeDays: 10),
      sampleUpkeep(pEveryKm: 15000),
      sampleWarranty(),
    ];

    final vBack = importBackup(exportBackup(vItems, fixedNow))!;

    expect(vBack.map((pItem) => pItem.id), ['a', 'u', 'w']);
    expect(vBack[0].noticeDays, 10);
    expect(vBack[1].history.single.km, 40000);
    expect(vBack[2].warrantyMonths, 12);
  });

  test('la sauvegarde porte la date et le nom de l\'appli', () {
    final vText = exportBackup([], fixedNow);

    expect(vText, contains('"app": "jalon"'));
    expect(vText, contains('"savedAt": "2026-12-06"'));
  });

  test('un texte qui n\'est pas une sauvegarde Jalon est refusé', () {
    expect(importBackup('bonjour'), isNull);
    expect(importBackup('[]'), isNull);
    expect(importBackup('{"items": []}'), isNull);
    expect(importBackup('{"app": "autre", "items": []}'), isNull);
    expect(importBackup('{"app": "jalon", "items": 3}'), isNull);
  });

  test('les éléments inutilisables sont écartés, les autres gardés', () {
    final vBack = importBackup(
      '{"app": "jalon", "items": [{"id": "a", "family": "subscription", "name": "Test"}, 5, {"id": 3}]}',
    )!;

    expect(vBack, hasLength(1));
    expect(vBack.single.name, 'Test');
  });
}
