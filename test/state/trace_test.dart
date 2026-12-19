import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/activity_log.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/storage/settings_store.dart';

import '../support/fakes.dart';

void main() {
  late ActivityLog vLog;
  late ActivityLog vBefore;

  setUp(() {
    vBefore = ActivityLog.current;
    vLog = ActivityLog.current = ActivityLog();
  });
  tearDown(() => ActivityLog.current = vBefore);

  List<String> messages(String pTopic) => [
    for (final vEntry in vLog.entries(pTopic: pTopic)) vEntry.message,
  ];

  test('les papiers rangés sont tracés avec ce qui a changé', () async {
    final vPapers = PapersController(MemoryPaperStore(const PaperData()), clock: () => fixedNow);
    await vPapers.load();
    await vPapers.addFolder('Dossier test');

    expect(messages('papiers').single, contains('1 dossiers (+1)'));
    expect(vLog.text, isNot(contains('Dossier test')));
  });

  test('les éléments ajoutés, modifiés et supprimés sont tracés sans leur nom', () async {
    final vItems = ItemsController(MemoryItemStore([]), clock: () => fixedNow);
    await vItems.load();
    final vItem = sampleSubscription();
    await vItems.save(vItem);
    await vItems.save(vItem.copyWith(note: 'autre'));
    await vItems.remove(vItem.id);

    final vLines = messages('elements');
    expect(vLines[0], contains('ajouté'));
    expect(vLines[1], contains('modifié'));
    expect(vLines[2], contains('supprimé'));
    expect(vLog.text, isNot(contains(vItem.name)));
  });

  test('les réglages changés sont tracés par leur nom, jamais leur valeur', () async {
    final vSettings = SettingsController(MemorySettingsStore(), pinIterations: 1000);
    await vSettings.load();
    await vSettings.setReminderHour(18);
    await vSettings.setPin('123456');

    final vLines = messages('reglages');
    expect(vLines.first, contains('reminderHour'));
    expect(vLines.any((pLine) => pLine.contains('verrou')), isTrue);
    expect(vLog.text, isNot(contains('123456')));
  });
}
