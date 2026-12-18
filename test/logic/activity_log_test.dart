import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/activity_log.dart';
import 'package:jalon/storage/crash_store.dart';

void main() {
  test('une ligne s\'écrit, se relit et garde son sujet', () {
    final vLine = activityLine(
      DateTime(2026, 12, 18, 10, 4, 5, 123),
      'rappels',
      '12 programmés\nok',
    );
    expect(vLine, '2026-12-18T10:04:05 | rappels | 12 programmés ok');
    final vEntry = parseActivityLine(vLine)!;
    expect(vEntry.at, DateTime(2026, 12, 18, 10, 4, 5));
    expect(vEntry.topic, 'rappels');
    expect(parseActivityLine('pas une ligne'), isNull);
    expect(parseActivityLine('hier | x | y'), isNull);
    expect(parseActivityLine('2026-12-18T10:04:05 |  | y'), isNull);
  });

  test('le journal se range, se filtre par sujet et garde les plus récentes', () async {
    final vStore = MemoryCrashStore();
    var vNow = DateTime(2026, 12, 18, 10);
    final vLog = ActivityLog(store: vStore, maxLines: 3, clock: () => vNow);
    for (final vTopic in ['rappels', 'pont', 'rappels', 'photos']) {
      vNow = vNow.add(const Duration(minutes: 1));
      vLog.note(vTopic, 'ok');
    }
    await Future<void>.delayed(Duration.zero);

    expect(vStore.saved, hasLength(3));
    expect(vLog.topics, ['photos', 'pont', 'rappels']);
    expect(vLog.entries().first.topic, 'photos');
    expect(vLog.entries(pTopic: 'rappels'), hasLength(1));

    final vAgain = ActivityLog(store: vStore);
    await vAgain.load();
    expect(vAgain.text.split('\n'), hasLength(3));
    await vAgain.clear();
    expect(vAgain.isEmpty, isTrue);
    expect(vStore.saved, isEmpty);
  });

  test('sans journal ouvert, noter va dans le journal en mémoire', () {
    final vBefore = ActivityLog.current;
    addTearDown(() => ActivityLog.current = vBefore);
    ActivityLog.current = ActivityLog();

    noteActivity('test', 'ok');

    expect(ActivityLog.current.entries().single.message, 'ok');
  });
}
