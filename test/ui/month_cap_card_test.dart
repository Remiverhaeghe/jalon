import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/month_cap.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/month_cap_card.dart';

import '../support/localized.dart';

void main() {
  testWidgets('la carte montre le cap par jour avec son feu, et se tait hors du mois', (
    pTester,
  ) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setRawSetting(
      monthCapKey,
      MonthCap(month: DateTime(2026, 12), perDayCents: 4200, daysLeft: 9).toJson(),
    );
    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: MonthCapCard(settings: vSettings, now: DateTime(2026, 12, 22)),
        ),
      ),
    );

    expect(find.byKey(const Key('home-month-cap')), findsOneWidget);
    expect(find.byKey(const Key('cap-light-good')), findsOneWidget);
    expect(find.textContaining('par jour'), findsOneWidget);
    expect(find.text('Encore 9 jours'), findsOneWidget);

    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: MonthCapCard(settings: vSettings, now: DateTime(2027, 1, 3)),
        ),
      ),
    );
    expect(find.byKey(const Key('home-month-cap')), findsNothing);
  });

  testWidgets('un appui sur la carte ouvre « Ma situation »', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setRawSetting(
      monthCapKey,
      MonthCap(month: DateTime(2026, 12), perDayCents: 4200, daysLeft: 9).toJson(),
    );
    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: MonthCapCard(settings: vSettings, now: DateTime(2026, 12, 22)),
        ),
      ),
    );

    await pTester.tap(find.byKey(const Key('home-month-cap')));
    await pTester.pumpAndSettle();

    expect(find.text('Ma situation'), findsWidgets);
    expect(find.byKey(const Key('money-cap')), findsOneWidget);
  });
}
