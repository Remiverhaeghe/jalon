import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/crash_log.dart';
import 'package:jalon/storage/crash_store.dart';

void main() {
  final vNow = DateTime(2026, 12, 6, 10);

  test('une erreur est notée avec son type et sa trace, jamais son message', () {
    final vLog = CrashLog();

    vLog.record(
      StateError('donnée perso fictive'),
      StackTrace.fromString('#0 a (x.dart:1)\n#1 b'),
      vNow,
    );

    expect(vLog.lines.single, contains('StateError'));
    expect(vLog.lines.single, contains('#0 a (x.dart:1)'));
    expect(vLog.text, isNot(contains('donnée perso')));
    expect(vLog.isEmpty, isFalse);
  });

  test('seules les dernières lignes sont gardées', () {
    final vLog = CrashLog(maxLines: 3);

    for (var vIndex = 0; vIndex < 5; vIndex++) {
      vLog.record(ArgumentError('x'), StackTrace.fromString('#0 f$vIndex'), vNow);
    }

    expect(vLog.lines, hasLength(3));
    expect(vLog.lines.first, contains('f2'));
    expect(vLog.lines.last, contains('f4'));
  });

  test('le journal se range et se relit, et se vide', () async {
    final vStore = MemoryCrashStore();
    final vLog = CrashLog(store: vStore);
    vLog.record(StateError('x'), StackTrace.fromString('#0 a'), vNow);
    await Future<void>.delayed(Duration.zero);

    expect(vStore.saved, hasLength(1));

    final vAgain = CrashLog(store: vStore);
    await vAgain.load();
    expect(vAgain.lines, hasLength(1));

    await vAgain.clear();
    expect(vAgain.isEmpty, isTrue);
    expect(vStore.saved, isEmpty);
  });
}
