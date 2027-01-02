import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/trip_plan.dart';
import 'package:jalon/logic/trips.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/storage/text_clipboard.dart';
import 'package:jalon/ui/trip_departure_screen.dart';

import '../support/localized.dart';

void main() {
  Future<SettingsController> settingsFor(String pDestination) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setTrip(
      Trip(
        id: 't',
        destination: pDestination,
        start: DateTime(2027, 5, 1),
        end: DateTime(2027, 5, 8),
        expenses: const [TripExpense(id: 'a', label: 'Vols', cents: 30000, planned: true)],
      ),
    );

    return vSettings;
  }

  testWidgets('la page de départ montre pièces, réservations et numéros, et recopie un numéro', (
    pTester,
  ) async {
    final vSettings = await settingsFor('Voyage en Italie');
    final vPapers = PapersController(
      MemoryPaperStore(
        const PaperData(
          folders: [PaperFolder(id: 'f', name: 'Moi')],
        ),
      ),
    );
    await vPapers.load();
    final vClipboard = MemoryClipboard();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(
      localized(
        TripDepartureScreen(
          settings: vSettings,
          tripId: 't',
          papers: vPapers,
          clipboard: vClipboard,
        ),
      ),
    );

    expect(find.byKey(const Key('departure-dates')), findsOneWidget);
    expect(find.byKey(const Key('departure-booking-a')), findsOneWidget);
    expect(find.byKey(const Key('departure-number-emergency')), findsOneWidget);

    await pTester.tap(find.byKey(const Key('departure-number-emergency')));
    await pTester.pump();

    expect(vClipboard.text, '112');
  });

  testWidgets('hors d\'Europe, pas de numéro commun ; sans papiers, pas d\'alerte', (
    pTester,
  ) async {
    final vSettings = await settingsFor('Voyage à Tokyo');
    await pTester.pumpWidget(localized(TripDepartureScreen(settings: vSettings, tripId: 't')));

    expect(find.byKey(const Key('departure-numbers-abroad')), findsOneWidget);
    expect(find.byKey(const Key('departure-identity-ok')), findsOneWidget);
  });

  testWidgets('un voyage disparu laisse une page vide', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await pTester.pumpWidget(localized(TripDepartureScreen(settings: vSettings, tripId: 'zz')));

    expect(find.byKey(const Key('departure-dates')), findsNothing);
  });
}
