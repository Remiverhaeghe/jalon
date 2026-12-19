import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/activity_log.dart';
import 'package:jalon/logic/self_test.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/file_sharer.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/activity_screen.dart';

import '../support/localized.dart';

void main() {
  testWidgets('le journal se filtre par sujet et s\'efface', (pTester) async {
    var vNow = DateTime(2026, 12, 18, 10);
    final vLog = ActivityLog(clock: () => vNow);
    vLog.note('rappels', '12 rappel(s) programmés');
    vNow = vNow.add(const Duration(minutes: 1));
    vLog.note('pont', '3 fichier(s) déposé(s)');

    await pTester.pumpWidget(localized(ActivityScreen(log: vLog)));
    await pTester.pumpAndSettle();

    expect(find.text('12 rappel(s) programmés'), findsOneWidget);
    expect(find.text('3 fichier(s) déposé(s)'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('activity-topic-pont')));
    await pTester.pumpAndSettle();
    expect(find.text('12 rappel(s) programmés'), findsNothing);

    await pTester.tap(find.byKey(const Key('activity-clear')));
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('activity-empty')), findsOneWidget);
  });

  testWidgets('le filtre garde les erreurs et le rapport se partage', (pTester) async {
    final vNow = DateTime(2026, 12, 18, 10);
    final vLog = ActivityLog(clock: () => vNow);
    vLog.note('rappels', 'tout va bien');
    vLog.note('pont', 'dépôt refusé', pLevel: LogLevel.error);
    final vSharer = _Sharer();

    await pTester.pumpWidget(
      localized(ActivityScreen(log: vLog, sharer: vSharer, clock: () => vNow)),
    );
    await pTester.pumpAndSettle();

    await pTester.tap(find.byKey(const Key('activity-errors')));
    await pTester.pumpAndSettle();
    expect(find.text('tout va bien'), findsNothing);
    expect(find.text('dépôt refusé'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('activity-report')));
    await pTester.pumpAndSettle();
    expect(vSharer.names, ['jalon-rapport.txt']);
    expect(vSharer.texts.single, contains('dépôt refusé'));
  });

  testWidgets('Tout tester montre un résultat par vérification', (pTester) async {
    final vLog = ActivityLog(clock: DateTime.now);
    vLog.note('rappels', 'un');
    vLog.note('pont', 'deux');

    await pTester.pumpWidget(
      localized(
        ActivityScreen(
          log: vLog,
          checks: [
            SelfCheck('data', () async => '3'),
            SelfCheck('pdf', () async => throw StateError('x')),
          ],
        ),
      ),
    );
    await pTester.pumpAndSettle();

    await pTester.tap(find.byKey(const Key('activity-selftest')));
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('selftest-data')), findsOneWidget);
    expect(find.byKey(const Key('selftest-pdf')), findsOneWidget);
    expect(find.text('StateError'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('selftest-close')));
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('selftest-data')), findsNothing);
  });

  testWidgets('l\'interrupteur règle le journal détaillé', (pTester) async {
    addTearDown(() => ActivityLog.detailed = false);
    final vSettings = SettingsController(MemorySettingsStore());
    await pTester.runAsync(vSettings.load);
    final vLog = ActivityLog(clock: DateTime.now);

    await pTester.pumpWidget(localized(ActivityScreen(log: vLog, settings: vSettings)));
    await pTester.pumpAndSettle();
    expect(vSettings.detailedLog, isFalse);

    await pTester.tap(find.byKey(const Key('activity-detailed')));
    await pTester.pump();
    await pTester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await pTester.pumpAndSettle();
    expect(vSettings.detailedLog, isTrue);
    expect(ActivityLog.detailed, isTrue);
  });
}

class _Sharer implements FileSharer {
  final names = <String>[];
  final texts = <String>[];

  @override
  Future<void> shareBytes(String pName, Uint8List pBytes, {required String pMime}) async {}

  @override
  Future<void> shareText(String pName, String pContent, {required String pMime}) async {
    names.add(pName);
    texts.add(pContent);
  }
}
