import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/meters.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/file_sharer.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/meters_screen.dart';

import '../support/localized.dart';

void main() {
  Future<SettingsController> open(
    WidgetTester pTester, {
    String? pPhoto,
    FileSharer? pSharer,
  }) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await pTester.pumpWidget(
      localized(
        MetersScreen(
          settings: vSettings,
          clock: () => DateTime(2026, 10, 12),
          readPhoto: pPhoto == null ? null : () async => pPhoto,
          sharer: pSharer ?? MemoryFileSharer(),
        ),
      ),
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

  testWidgets('l\'index se lit sur une photo du compteur', (pTester) async {
    final vSettings = await open(pTester, pPhoto: 'Compteur\n0 1 2 3 4,5\nm3');
    await pTester.runAsync(
      () => vSettings.setMeters([const Meter(id: 'm', kind: MeterKind.water)]),
    );
    await pTester.pumpAndSettle();

    await pTester.tap(find.byKey(const Key('meter-read-m')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('reading-photo')));
    await pTester.pumpAndSettle();

    expect(find.text('1234.5'), findsOneWidget);
    expect(find.byKey(const Key('reading-photo-message')), findsOneWidget);
  });

  testWidgets('le fichier des compteurs se partage avec Home, sauf sans compteur', (pTester) async {
    final vSharer = MemoryFileSharer();
    final vSettings = await open(pTester, pSharer: vSharer);
    expect(pTester.widget<IconButton>(find.byKey(const Key('meters-share'))).onPressed, isNull);

    await vSettings.setMeters([
      Meter(
        id: 'e',
        kind: MeterKind.electricity,
        readings: [MeterReading(date: DateTime(2026, 10, 1), value: 1200)],
      ),
    ]);
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('meters-share')));
    await pTester.pumpAndSettle();

    final vFile = vSharer.shared.single;
    expect(vFile.name, 'jalon-compteurs.json');
    expect(vFile.content, contains('"format": "jalon-compteurs"'));
    expect(vFile.content, contains('"electricity"'));
  });
}
