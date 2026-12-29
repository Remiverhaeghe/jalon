import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/net_worth.dart';
import 'package:jalon/state/holdings_store.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/places_curve_screen.dart';

import '../support/localized.dart';

void main() {
  test('un point de la courbe garde ce que chaque lieu contenait, et relit les anciens points', () {
    final vHistory = recordNetWorth(
      const [],
      DateTime(2026, 11),
      100,
      pPlaces: {'bank': 60, 'stocks': 40},
    );
    final vBack = netWorthHistoryFromJson(netWorthHistoryToJson(vHistory));

    expect(vBack.single.places, {'bank': 60, 'stocks': 40});
    expect(NetWorthPoint.fromJson({'m': '2026-10', 'n': 5})!.places, isEmpty);
    expect(
      placeCents([
        const Holding(id: 'a', name: 'Livret fictif', kind: HoldingKind.available, cents: 500),
      ]),
      {'bank': 500},
    );
  });

  testWidgets('une ligne par lieu avec sa valeur du dernier mois', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.recordNetWorthNow(DateTime(2026, 10), 100000, pPlaces: {'bank': 60000});
    await vSettings.recordNetWorthNow(
      DateTime(2026, 11),
      150000,
      pPlaces: {'bank': 70000, 'stocks': 80000},
    );
    await pTester.pumpWidget(localized(PlacesCurveScreen(settings: vSettings)));

    expect(find.byKey(const Key('places-curve-bank')), findsOneWidget);
    expect(find.byKey(const Key('places-curve-stocks')), findsOneWidget);
    expect(find.byKey(const Key('places-curve-lifeInsurance')), findsNothing);
  });
}
