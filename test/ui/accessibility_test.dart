import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/ui/home_screen.dart';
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
      expect(find.text('Streaming test'), findsOneWidget);
    });
  }
}
