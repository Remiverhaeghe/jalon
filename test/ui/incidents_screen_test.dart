import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/incidents.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/incidents_screen.dart';

import '../support/fakes.dart';

import '../support/localized.dart';

void main() {
  var now = DateTime(2026, 12, 18, 10);

  Future<SettingsController> open(WidgetTester pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await pTester.pumpWidget(localized(IncidentsScreen(settings: vSettings, clock: () => now)));
    await pTester.pumpAndSettle();

    return vSettings;
  }

  testWidgets('noter un vol, le déclarer puis le clore avec l\'indemnité', (pTester) async {
    now = DateTime(2026, 12, 18, 10);
    final vSettings = await open(pTester);
    expect(find.textContaining('Note un sinistre'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('incident-add')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('incident-title')), 'Vélo volé');
    await pTester.tap(find.byKey(const Key('incident-kind-theft')));
    await pTester.pump();
    await pTester.tap(find.byKey(const Key('incident-save')));
    await pTester.pumpAndSettle();

    final vId = vSettings.incidents.single.id;
    expect(vSettings.incidents.single.kind, IncidentKind.theft);
    expect(find.textContaining('jusqu\'au 22/12/2026'), findsOneWidget);

    await pTester.tap(find.byKey(Key('incident-declare-$vId')));
    await pTester.pumpAndSettle();
    expect(vSettings.incidents.single.declaredOn, DateTime(2026, 12, 18));
    expect(find.textContaining('Déclaré le 18/12/2026'), findsOneWidget);

    await pTester.tap(find.byKey(Key('incident-close-$vId')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('incident-received')), '120');
    await pTester.tap(find.byKey(const Key('incident-close-save')));
    await pTester.pumpAndSettle();

    expect(vSettings.incidents.single.receivedCents, 12000);
    expect(vSettings.incidents.single.isClosed, isTrue);
    expect(find.byKey(Key('incident-declare-$vId')), findsNothing);
    expect(find.byKey(Key('incident-close-$vId')), findsNothing);
  });

  testWidgets('un délai dépassé est signalé, un titre vide n\'est pas noté, on peut retirer', (
    pTester,
  ) async {
    now = DateTime(2026, 12, 18, 10);
    final vSettings = await open(pTester);

    await pTester.tap(find.byKey(const Key('incident-add')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('incident-save')));
    await pTester.pumpAndSettle();
    expect(vSettings.incidents, isEmpty);

    await pTester.tap(find.byKey(const Key('incident-add')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('incident-title')), 'Fuite');
    await pTester.tap(find.byKey(const Key('incident-save')));
    await pTester.pumpAndSettle();
    final vId = vSettings.incidents.single.id;

    now = DateTime(2027, 1, 20);
    await pTester.pumpWidget(const SizedBox());
    await pTester.pumpWidget(localized(IncidentsScreen(settings: vSettings, clock: () => now)));
    await pTester.pumpAndSettle();
    expect(find.textContaining('Délai minimal dépassé'), findsOneWidget);

    await pTester.tap(find.byKey(Key('incident-remove-$vId')));
    await pTester.pumpAndSettle();
    expect(vSettings.incidents, isEmpty);
  });

  testWidgets('une photo se joint au sinistre et reste après rechargement', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    final vProofs = MemoryProofStore();
    await vSettings.setIncidents([
      Incident(
        id: 'i1',
        title: 'Dégât des eaux',
        kind: IncidentKind.general,
        discoveredOn: DateTime(2026, 12, 17),
      ),
    ]);
    await pTester.pumpWidget(
      localized(IncidentsScreen(settings: vSettings, proofs: vProofs, clock: () => now)),
    );
    await pTester.pumpAndSettle();

    await pTester.tap(find.byKey(const Key('incident-photo-add-i1')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('incident-attach-camera')));
    await pTester.pumpAndSettle();

    expect(vSettings.incidents.single.photos, ['photo.jpg']);
    expect(find.byKey(const Key('incident-photo-i1-0')), findsOneWidget);

    await pTester.tap(find.byKey(const Key('incident-remove-i1')));
    await pTester.pumpAndSettle();
    expect(vProofs.removed, ['photo.jpg']);
    expect(vSettings.incidents, isEmpty);
  });

  testWidgets('sans stockage des photos, le bouton n\'apparaît pas', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setIncidents([
      Incident(
        id: 'i1',
        title: 'Vol',
        kind: IncidentKind.theft,
        discoveredOn: DateTime(2026, 12, 17),
      ),
    ]);
    await pTester.pumpWidget(localized(IncidentsScreen(settings: vSettings, clock: () => now)));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('incident-photo-add-i1')), findsNothing);
  });
}
