import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/move_checklist.dart';
import 'package:jalon/state/move_store.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/move_screen.dart';

import '../support/localized.dart';

void main() {
  testWidgets('cocher une démarche la garde et met le compte à jour', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(MoveScreen(settings: vSettings)));

    expect(find.text('0 sur 12 faites'), findsOneWidget);
    await pTester.tap(find.byKey(const Key('move-bank')));
    await pTester.pumpAndSettle();

    expect(vSettings.movesDone, {MoveStep.bank});
    expect(find.text('1 sur 12 faites'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('move-bank')));
    await pTester.pumpAndSettle();

    expect(vSettings.movesDone, isEmpty);
  });
}
