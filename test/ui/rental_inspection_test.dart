import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/rental.dart';
import 'package:jalon/logic/rental_inspection.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/file_sharer.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/rental_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

Future<SettingsController> open(
  WidgetTester pTester,
  RentalData pData, {
  FileSharer pSharer = const SystemFileSharer(),
}) async {
  final vSettings = SettingsController(MemorySettingsStore());
  await vSettings.load();
  await vSettings.setRental(pData);
  pTester.view.physicalSize = const Size(800, 3200);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await pTester.pumpWidget(
    localized(RentalScreen(settings: vSettings, now: fixedNow, sharer: pSharer)),
  );

  return vSettings;
}

void main() {
  final vEntry = RentalInspection(
    id: 'e',
    unitId: 'v',
    kind: InspectionKind.entry,
    date: DateTime(2024, 9, 1),
    rooms: const [RoomCheck(name: 'Salon')],
  );
  final vExit = RentalInspection(
    id: 's',
    unitId: 'v',
    kind: InspectionKind.exit,
    date: DateTime(2026, 8, 31),
    rooms: const [RoomCheck(name: 'Salon', state: RoomState.damaged)],
  );
  final vData = RentalData(
    units: const [RentalUnit(id: 'v', name: 'Studio fictif')],
    inspections: [vEntry, vExit],
  );

  testWidgets('la sortie signale les pièces plus abîmées qu\'à l\'entrée', (pTester) async {
    await open(pTester, vData);

    expect(find.byKey(const Key('inspection-e')), findsOneWidget);
    expect(find.byKey(const Key('inspection-s')), findsOneWidget);
    expect(find.textContaining('1 pièce plus abîmée'), findsOneWidget);
  });

  testWidgets('un état des lieux se saisit pièce par pièce', (pTester) async {
    final vSettings = await open(
      pTester,
      const RentalData(
        units: [RentalUnit(id: 'v', name: 'Studio fictif')],
      ),
    );

    await pTester.tap(find.byKey(const Key('inspection-add-v')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('inspection-room-add')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('inspection-room-0')), 'Salon');
    await pTester.enterText(find.byKey(const Key('inspection-room-note-0')), 'Rayures');
    await pTester.tap(find.byKey(const Key('inspection-state-0')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.text('Usé').last);
    await pTester.pumpAndSettle();
    await pTester.tap(find.text('Sortie'));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('inspection-save')));
    await pTester.pumpAndSettle();

    final vSaved = vSettings.rental.inspections.single;
    expect(vSaved.kind, InspectionKind.exit);
    expect(vSaved.rooms.single.name, 'Salon');
    expect(vSaved.rooms.single.state, RoomState.worn);
    expect(vSaved.rooms.single.note, 'Rayures');
  });

  testWidgets('le PDF d\'une sortie est partagé avec la comparaison', (pTester) async {
    final vSharer = MemoryFileSharer();
    await open(pTester, vData, pSharer: vSharer);

    await pTester.tap(find.byKey(const Key('inspection-share-s')));
    await pTester.pumpAndSettle();

    expect(vSharer.sharedBytes, hasLength(1));
    expect(vSharer.sharedBytes.single.name, contains('etat-des-lieux-exit'));
    expect(vSharer.sharedBytes.single.mime, 'application/pdf');
  });
}
