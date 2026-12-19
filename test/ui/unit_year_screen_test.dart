import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/rental.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/unit_year_screen.dart';

import '../support/localized.dart';

void main() {
  testWidgets('sans logement, l\'écran l\'explique', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await pTester.pumpWidget(
      localized(UnitYearScreen(settings: vSettings, clock: () => DateTime(2026, 12, 20))),
    );
    await pTester.pumpAndSettle();

    expect(find.textContaining('Aucun logement loué'), findsOneWidget);
  });

  testWidgets('un logement montre loyers, dépenses et solde, année par année', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setRental(
      const RentalData(
        units: [RentalUnit(id: 'a', name: 'Studio fictif')],
        rents: [
          RentalRent(unitId: 'a', year: 2026, cents: 600000),
          RentalRent(unitId: 'a', year: 2025, cents: 500000),
        ],
      ),
    );
    await pTester.pumpWidget(
      localized(UnitYearScreen(settings: vSettings, clock: () => DateTime(2026, 12, 20))),
    );
    await pTester.pumpAndSettle();

    expect(find.text('Studio fictif'), findsOneWidget);
    expect(find.textContaining('6'), findsWidgets);
    final vFirst = pTester.widget<ListTile>(find.byKey(const Key('unit-year-a'))).subtitle as Text;
    expect(vFirst.data, matches(RegExp(r'Loyers 6.000,00.*dépenses 0,00.*solde 6.000,00')));

    await pTester.tap(find.byKey(const Key('unit-year-previous')));
    await pTester.pumpAndSettle();
    final vPrevious =
        pTester.widget<ListTile>(find.byKey(const Key('unit-year-a'))).subtitle as Text;

    expect(vPrevious.data, matches(RegExp(r'Loyers 5.000,00')));
  });
}
