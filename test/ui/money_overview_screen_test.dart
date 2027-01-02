import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/advances.dart';
import 'package:jalon/logic/money.dart';
import 'package:jalon/logic/month_cap.dart';
import 'package:jalon/logic/net_worth.dart';
import 'package:jalon/state/advances_store.dart';
import 'package:jalon/state/holdings_store.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/money_overview_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

void main() {
  testWidgets(
    'sans rien de saisi, tout est en ordre et seuls le patrimoine et les crédits sont là',
    (pTester) async {
      final vSettings = SettingsController(MemorySettingsStore());
      await vSettings.load();
      await pTester.pumpWidget(localized(MoneyOverviewScreen(settings: vSettings, now: fixedNow)));

      expect(find.text('Tout est en ordre'), findsOneWidget);
      expect(find.byKey(const Key('money-net')), findsOneWidget);
      expect(find.byKey(const Key('money-debt')), findsOneWidget);
      expect(find.byKey(const Key('money-goal')), findsNothing);
      expect(find.byKey(const Key('job-overview')), findsNothing);
      expect(find.text('Pas encore de prévision'), findsOneWidget);
    },
  );

  testWidgets('un cap rouge et un objectif lointain donnent deux points à regarder', (
    pTester,
  ) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setRawSetting(
      monthCapKey,
      MonthCap(month: DateTime(2026, 12), perDayCents: -500, daysLeft: 10).toJson(),
    );
    await vSettings.setHolding(
      const Holding(id: 'a', name: 'Compte test', kind: HoldingKind.available, cents: 10000),
    );
    await vSettings.setNetWorthGoal(100000);
    await pTester.pumpWidget(localized(MoneyOverviewScreen(settings: vSettings, now: fixedNow)));

    expect(find.text('2 points à regarder'), findsOneWidget);
    expect(find.byKey(const Key('money-have-owe')), findsOneWidget);
    expect(find.textContaining("J'ai"), findsOneWidget);
    expect(find.textContaining('Je dois'), findsOneWidget);
    expect(find.byKey(const Key('money-cap-bad')), findsOneWidget);
    expect(find.byKey(const Key('money-goal-watch')), findsOneWidget);
    expect(find.text('10 %'), findsOneWidget);
    expect(find.text(formatMoney(10000, pLanguage: 'fr')), findsOneWidget);
  });

  testWidgets('l\'argent reçu d\'un proche est montré à part et sorti du patrimoine net', (
    pTester,
  ) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setHolding(
      const Holding(id: 'a', name: 'Compte test', kind: HoldingKind.available, cents: 100000),
    );
    await vSettings.setAdvance(
      Advance(
        id: 'p',
        who: 'Proche test',
        label: 'Confié',
        cents: -30000,
        date: DateTime(2026, 12, 1),
        repaidCents: 5000,
      ),
    );
    await pTester.pumpWidget(localized(MoneyOverviewScreen(settings: vSettings, now: fixedNow)));

    expect(find.byKey(const Key('money-held')), findsOneWidget);
    expect(find.text(formatMoney(25000, pLanguage: 'fr')), findsOneWidget);
    expect(find.text(formatMoney(75000, pLanguage: 'fr')), findsOneWidget);
  });
}
