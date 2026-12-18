import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/meters.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/meters_screen.dart';

import '../support/localized.dart';

void main() {
  Future<SettingsController> open(WidgetTester pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await pTester.pumpWidget(
      localized(MetersScreen(settings: vSettings, clock: () => DateTime(2026, 10, 12))),
    );
    await pTester.pumpAndSettle();

    return vSettings;
  }

  testWidgets('ajouter un compteur puis un relevé', (pTester) async {
    final vSettings = await open(pTester);

    await pTester.tap(find.byKey(const Key('meter-add')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('meter-save')));
    await pTester.pumpAndSettle();

    final vId = vSettings.meters.single.id;
    expect(vSettings.meters.single.kind, MeterKind.water);
    expect(find.text('Pas encore de relevé.'), findsOneWidget);

    await pTester.tap(find.byKey(Key('meter-read-$vId')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('reading-value')), '123,5');
    await pTester.pump();
    await pTester.tap(find.byKey(const Key('reading-save')));
    await pTester.pumpAndSettle();

    expect(vSettings.meters.single.last!.value, 123.5);
    expect(find.textContaining('Dernier relevé : 123,5 m³'), findsOneWidget);
  });

  testWidgets('une fuite probable est dite sur la carte', (pTester) async {
    final vSettings = await open(pTester);
    await pTester.runAsync(
      () => vSettings.setMeters([
        Meter(
          id: 'm',
          kind: MeterKind.water,
          readings: [
            MeterReading(date: DateTime(2026, 9, 1), value: 100),
            MeterReading(date: DateTime(2026, 9, 11), value: 101),
            MeterReading(date: DateTime(2026, 9, 21), value: 102),
            MeterReading(date: DateTime(2026, 10, 1), value: 103),
            MeterReading(date: DateTime(2026, 10, 11), value: 106),
          ],
        ),
      ]),
    );
    await pTester.pumpAndSettle();

    expect(find.textContaining('Fuite probable'), findsOneWidget);
    expect(find.byKey(const Key('meter-per-day-m')), findsOneWidget);
  });
}
