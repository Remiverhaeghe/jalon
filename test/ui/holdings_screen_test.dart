import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/net_worth.dart';
import 'package:jalon/state/holdings_store.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/storage/file_sharer.dart';
import 'package:jalon/ui/holdings_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

void main() {
  testWidgets('on ajoute un compte bloqué, le patrimoine se calcule, on le retire', (
    pTester,
  ) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await pTester.pumpWidget(localized(HoldingsScreen(settings: vSettings, now: fixedNow)));

    await pTester.tap(find.byKey(const Key('holding-add')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('holding-name')), 'Placement test');
    await pTester.enterText(find.byKey(const Key('holding-amount')), '1500,50');
    await pTester.tap(find.text('Bloqué'));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('holding-save')));
    await pTester.pumpAndSettle();

    expect(vSettings.holdings.single.cents, 150050);
    expect(find.byKey(const Key('holdings-summary')), findsOneWidget);
    expect(find.text('Placement test'), findsOneWidget);
    expect(vSettings.netWorthHistory.single.netCents, 150050);
    expect(find.byKey(const Key('holdings-curve')), findsNothing);

    await pTester.tap(find.byKey(Key('holding-delete-${vSettings.holdings.single.id}')));
    await pTester.pumpAndSettle();
    expect(vSettings.holdings, isEmpty);
    expect(find.text('Aucun compte suivi.'), findsOneWidget);
  });

  testWidgets('le bouton d\'export partage le CSV des saisies', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    final vSharer = MemoryFileSharer();
    await pTester.pumpWidget(
      localized(HoldingsScreen(settings: vSettings, now: fixedNow, sharer: vSharer)),
    );

    await pTester.tap(find.byKey(const Key('holdings-export')));
    await pTester.pumpAndSettle();

    expect(vSharer.shared.single.name, 'jalon-saisies.csv');
    expect(vSharer.shared.single.mime, 'text/csv');
    expect(vSharer.shared.single.content, startsWith('type;nom;montant;detail'));
  });

  testWidgets('on fixe un objectif et la barre avance avec le net', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setHolding(
      const Holding(id: 'a', name: 'Compte test', kind: HoldingKind.available, cents: 100000),
    );
    await pTester.pumpWidget(localized(HoldingsScreen(settings: vSettings, now: fixedNow)));

    await pTester.tap(find.byKey(const Key('holdings-goal')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('holdings-goal-amount')), '4000');
    await pTester.tap(find.byKey(const Key('holdings-goal-save')));
    await pTester.pumpAndSettle();

    expect(vSettings.netWorthGoalCents, 400000);
    final vBar = pTester.widget<LinearProgressIndicator>(
      find.byKey(const Key('holdings-goal-progress')),
    );
    expect(vBar.value, 0.25);
  });

  testWidgets(
    'les valeurs anciennes ou jamais datées sont signalées, une valeur revue ne l\'est plus',
    (pTester) async {
      final vSettings = SettingsController(MemorySettingsStore());
      await vSettings.load();
      await vSettings.setHolding(
        Holding(
          id: 'a',
          name: 'Compte test',
          kind: HoldingKind.available,
          cents: 1000,
          updatedOn: DateTime(2026, 1, 1),
        ),
      );
      await pTester.pumpWidget(localized(HoldingsScreen(settings: vSettings, now: fixedNow)));

      expect(find.text('1 valeur à mettre à jour'), findsOneWidget);

      await vSettings.setHolding(
        const Holding(id: 'a', name: 'Compte test', kind: HoldingKind.available, cents: 1000),
      );
      await pTester.pump();

      expect(find.byKey(const Key('holdings-stale')), findsNothing);
    },
  );

  testWidgets(
    'la répartition donne la part de chaque lieu et alerte quand tout est au même endroit',
    (pTester) async {
      final vSettings = SettingsController(MemorySettingsStore());
      await vSettings.load();
      await vSettings.setHolding(
        const Holding(id: 'a', name: 'Compte test', kind: HoldingKind.available, cents: 100000),
      );
      await pTester.pumpWidget(localized(HoldingsScreen(settings: vSettings, now: fixedNow)));

      expect(find.byKey(const Key('diversity-bad')), findsOneWidget);
      expect(find.textContaining('100 % au même endroit'), findsOneWidget);

      await vSettings.setHolding(
        const Holding(
          id: 'b',
          name: 'Assurance vie test',
          kind: HoldingKind.blocked,
          cents: 100000,
        ),
      );
      await pTester.pump();

      expect(find.byKey(const Key('diversity-good')), findsOneWidget);
      expect(find.textContaining('50 %'), findsWidgets);
    },
  );

  testWidgets('la date d\'ouverture d\'une assurance vie donne ses huit ans', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setHolding(
      Holding(
        id: 'a',
        name: 'Assurance vie test',
        kind: HoldingKind.blocked,
        cents: 100000,
        openedOn: DateTime(2019, 1, 10),
      ),
    );
    await pTester.pumpWidget(localized(HoldingsScreen(settings: vSettings, now: fixedNow)));

    expect(find.byKey(const Key('milestone-a')), findsOneWidget);
    expect(find.textContaining('8 ans'), findsOneWidget);
  });

  testWidgets('la clause bénéficiaire d\'une assurance vie est à relire, puis marquée faite', (
    pTester,
  ) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setHolding(
      const Holding(id: 'a', name: 'Assurance vie test', kind: HoldingKind.blocked, cents: 1000),
    );
    await pTester.pumpWidget(localized(HoldingsScreen(settings: vSettings, now: fixedNow)));

    expect(find.byKey(const Key('beneficiary-a')), findsOneWidget);

    await pTester.tap(find.byKey(const Key('beneficiary-done-a')));
    await pTester.pump();

    expect(find.byKey(const Key('beneficiary-a')), findsNothing);
    expect(vSettings.holdings.single.beneficiaryOn, DateTime(2026, 12, 6));
  });
}
