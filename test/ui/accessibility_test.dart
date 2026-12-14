import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/vault.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/home_screen.dart';
import 'package:jalon/ui/reviews_screen.dart';
import 'package:jalon/ui/savings_screen.dart';
import 'package:jalon/ui/vault_screen.dart';
import 'package:jalon/ui/theme.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

/// Rapport de contraste WCAG entre deux couleurs.
double contrast(Color pA, Color pB) {
  final vA = pA.computeLuminance();
  final vB = pB.computeLuminance();
  final vLight = vA > vB ? vA : vB;
  final vDark = vA > vB ? vB : vA;

  return (vLight + 0.05) / (vDark + 0.05);
}

void main() {
  const vMinText = 4.5;

  for (final vEntry in {'nuit': JalonColors.night, 'jour': JalonColors.day}.entries) {
    group('contraste ${vEntry.key}', () {
      final vColors = vEntry.value;
      final vTexts = {
        'texte': vColors.text,
        'texte secondaire': vColors.muted,
        'abonnement': vColors.subscription,
        'entretien': vColors.upkeep,
        'garantie': vColors.warranty,
      };

      for (final vText in vTexts.entries) {
        test('${vText.key} se lit sur le fond et sur les cartes', () {
          expect(contrast(vText.value, vColors.ground), greaterThanOrEqualTo(vMinText));
          expect(contrast(vText.value, vColors.surface), greaterThanOrEqualTo(vMinText));
        });
      }
    });
  }

  for (final vScale in [1.5, 2.0]) {
    testWidgets('l\'accueil tient sans débordement avec une police à ${vScale}x', (pTester) async {
      final vItems = ItemsController(
        MemoryItemStore([sampleSubscription(), sampleUpkeep()]),
        clock: () => fixedNow,
      );
      await vItems.load();
      pTester.view.physicalSize = const Size(720, 1600);
      pTester.view.devicePixelRatio = 2;
      addTearDown(pTester.view.reset);

      pTester.platformDispatcher.textScaleFactorTestValue = vScale;
      addTearDown(pTester.platformDispatcher.clearTextScaleFactorTestValue);

      await pTester.pumpWidget(localized(HomeScreen(items: vItems)));
      await pTester.pump();

      expect(pTester.takeException(), isNull);
      expect(find.text('Jalon'), findsOneWidget);
    });
  }

  group('lecteur d\'écran et cibles tactiles des écrans récents', () {
    Future<Widget> vault() async {
      final vSettings = SettingsController(MemorySettingsStore());
      await vSettings.setVaultEntry(const VaultEntry(id: 'a', label: 'Mutuelle', value: '123456'));

      return VaultScreen(settings: vSettings);
    }

    Future<Widget> reviews() async {
      final vItems = ItemsController(
        MemoryItemStore([sampleSubscription()]),
        clock: () => fixedNow,
      );
      await vItems.load();

      return ReviewsScreen(items: vItems);
    }

    Widget savings() =>
        SavingsScreen(settings: SettingsController(MemorySettingsStore()), now: fixedNow);

    final vBuilders = <String, Future<Widget> Function()>{
      'coffre': vault,
      'bilans': reviews,
      'objectifs d\'épargne': () async => savings(),
    };

    for (final vEntry in vBuilders.entries) {
      testWidgets('${vEntry.key} : cibles de 48 points et boutons nommés', (pTester) async {
        final vHandle = pTester.ensureSemantics();
        await pTester.pumpWidget(localized(await vEntry.value()));
        await pTester.pump();

        await expectLater(pTester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(pTester, meetsGuideline(labeledTapTargetGuideline));
        vHandle.dispose();
      });

      testWidgets('${vEntry.key} : police à 2x sans débordement', (pTester) async {
        pTester.view.physicalSize = const Size(720, 1600);
        pTester.view.devicePixelRatio = 2;
        addTearDown(pTester.view.reset);
        pTester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(pTester.platformDispatcher.clearTextScaleFactorTestValue);

        await pTester.pumpWidget(localized(await vEntry.value()));
        await pTester.pump();

        expect(pTester.takeException(), isNull);
      });
    }
  });
}
