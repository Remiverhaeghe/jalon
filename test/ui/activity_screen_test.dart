import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/activity_log.dart';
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
}
