import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/ui/home_screen.dart';
import 'package:jalon/ui/theme.dart';
import 'package:jalon/ui/wheel_painter.dart';

import '../support/localized.dart';

void main() {
  testWidgets('sans échéance, le cadran vide et le message d\'accueil s\'affichent', (
    pTester,
  ) async {
    await pTester.pumpWidget(localized(const HomeScreen()));

    expect(find.text('Jalon'), findsOneWidget);
    expect(find.text('Rien à venir'), findsOneWidget);
    expect(find.text('aucune échéance'), findsOneWidget);
    const vLabel = 'Cadran des 60 prochains jours';
    expect(
      find.byWidgetPredicate((pItem) => pItem is Semantics && pItem.properties.label == vLabel),
      findsOneWidget,
    );
  });

  test('l\'anneau se redessine seulement quand sa couleur ou son épaisseur change', () {
    const vBase = WheelPainter(track: Color(0xFF22344F));

    expect(vBase.shouldRepaint(const WheelPainter(track: Color(0xFF22344F))), isFalse);
    expect(vBase.shouldRepaint(const WheelPainter(track: Color(0xFF000000))), isTrue);
    expect(
      vBase.shouldRepaint(const WheelPainter(track: Color(0xFF22344F), strokeWidth: 20)),
      isTrue,
    );
  });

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
}
