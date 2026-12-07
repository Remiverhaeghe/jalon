import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/money.dart';
import 'package:jalon/logic/wheel.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/ui/home_screen.dart';
import 'package:jalon/ui/theme.dart';
import 'package:jalon/ui/wheel_painter.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

Future<ItemsController> open(WidgetTester pTester, MemoryItemStore pStore) async {
  final vItems = ItemsController(pStore, clock: () => fixedNow);
  await vItems.load();
  await pTester.pumpWidget(localized(HomeScreen(items: vItems)));

  return vItems;
}

void main() {
  testWidgets('sans échéance, le cadran vide et le message d\'accueil s\'affichent', (
    pTester,
  ) async {
    await open(pTester, MemoryItemStore());

    expect(find.text('Jalon'), findsOneWidget);
    expect(find.text('Rien à venir'), findsOneWidget);
    expect(find.text('aucune échéance'), findsOneWidget);
    const vLabel = 'Cadran des 60 prochains jours';
    expect(
      find.byWidgetPredicate((pItem) => pItem is Semantics && pItem.properties.label == vLabel),
      findsOneWidget,
    );
  });

  testWidgets('un abonnement apparaît avec son écart en jours, et les totaux se calculent', (
    pTester,
  ) async {
    await open(pTester, MemoryItemStore([sampleSubscription()]));

    expect(find.text('Streaming test'), findsOneWidget);
    expect(find.text('J-14'), findsOneWidget);
    expect(find.text('1 échéance'), findsOneWidget);
    expect(find.text('Abonnement · ${formatMoney(1399)}'), findsOneWidget);
    expect(find.text('${formatMoney(1399)} par mois'), findsOneWidget);
    expect(find.text('${formatMoney(16788)} par an'), findsOneWidget);
    expect(find.text('Rien à venir'), findsNothing);
  });

  testWidgets('la fin du préavis s\'affiche comme une échéance à part', (pTester) async {
    await open(pTester, MemoryItemStore([sampleSubscription(pNoticeDays: 10)]));

    expect(find.text('J-14'), findsOneWidget);
    expect(find.text('J-4'), findsOneWidget);
    expect(find.text('Abonnement · fin du préavis'), findsOneWidget);
  });

  testWidgets('un abonnement résilié est rangé sous « Résiliés » et sort des totaux', (
    pTester,
  ) async {
    await open(pTester, MemoryItemStore([sampleSubscription(pStopped: true)]));

    expect(find.text('Arrêtés'), findsOneWidget);
    expect(find.text('Résilié'), findsOneWidget);
    expect(find.textContaining('par mois'), findsNothing);
    expect(find.text('J-14'), findsNothing);
  });

  testWidgets('la légende nomme les trois familles', (pTester) async {
    await open(pTester, MemoryItemStore());

    expect(find.text('Abonnement'), findsOneWidget);
    expect(find.text('Entretien'), findsOneWidget);
    expect(find.text('Garantie'), findsOneWidget);
  });

  test(
    'le cadran se redessine seulement quand ses couleurs, ses points ou son épaisseur changent',
    () {
      const vColors = JalonColors.night;
      const vDot = WheelDot(family: DueFamily.upkeep, fraction: 0.25, layer: 0);
      const vBase = WheelPainter(colors: vColors, dots: [vDot]);

      expect(vBase.shouldRepaint(const WheelPainter(colors: vColors, dots: [vDot])), isFalse);
      expect(
        vBase.shouldRepaint(
          WheelPainter(
            colors: vColors.copyWith(track: const Color(0xFF000000)),
            dots: const [vDot],
          ),
        ),
        isTrue,
      );
      expect(vBase.shouldRepaint(const WheelPainter(colors: vColors)), isTrue);
      expect(
        vBase.shouldRepaint(const WheelPainter(colors: vColors, dots: [vDot], strokeWidth: 20)),
        isTrue,
      );
    },
  );

  test('le thème porte la palette de Jalon et sait la mélanger', () {
    final vTheme = buildTheme();
    final vColors = vTheme.extension<JalonColors>()!;
    final vHalf = JalonColors.night.lerp(
      JalonColors.night.copyWith(ground: const Color(0xFF000000)),
      0.5,
    );

    expect(vColors.subscription, const Color(0xFFE0B24A));
    expect(vHalf.ground, isNot(JalonColors.night.ground));
    expect(JalonColors.night.lerp(null, 0.5), JalonColors.night);
  });

  testWidgets('le coût moyen annuel des entretiens s\'affiche quand des coûts sont notés', (
    pTester,
  ) async {
    final vUpkeep = sampleUpkeep().copyWith(
      history: [DoneEntry(date: DateTime(2025, 12, 1), costCents: 9000)],
    );
    await open(pTester, MemoryItemStore([vUpkeep]));

    expect(find.text('${formatMoney(9000)} d\'entretien par an, en moyenne'), findsOneWidget);
  });

  testWidgets('un abonnement suspendu sort des totaux', (pTester) async {
    final vPaused = sampleSubscription().copyWith(pausedUntil: DateTime(2027, 1, 6));
    await open(pTester, MemoryItemStore([vPaused]));

    expect(find.textContaining('par mois'), findsNothing);
  });
}
