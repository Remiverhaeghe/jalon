import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/ui/theme.dart';

double ratio(Color pA, Color pB) {
  final vA = pA.computeLuminance();
  final vB = pB.computeLuminance();

  return (vA > vB ? vA + 0.05 : vB + 0.05) / (vA > vB ? vB + 0.05 : vA + 0.05);
}

void main() {
  for (final vEntry in {'nuit': JalonColors.nightHigh, 'jour': JalonColors.dayHigh}.entries) {
    test('palette ${vEntry.key} à fort contraste : textes au moins 7:1, familles au moins 7:1', () {
      final vColors = vEntry.value;

      expect(ratio(vColors.text, vColors.ground), greaterThanOrEqualTo(7));
      expect(ratio(vColors.muted, vColors.ground), greaterThanOrEqualTo(7));
      expect(ratio(vColors.muted, vColors.surface), greaterThanOrEqualTo(7));
      for (final vFamily in [vColors.subscription, vColors.upkeep, vColors.warranty]) {
        expect(ratio(vFamily, vColors.surface), greaterThanOrEqualTo(7));
      }
    });
  }

  test('le thème à fort contraste prend la palette correspondante', () {
    final vNight = buildTheme(pHighContrast: true).extension<JalonColors>()!;
    final vDay = buildTheme(
      pBrightness: Brightness.light,
      pHighContrast: true,
    ).extension<JalonColors>()!;

    expect(vNight.text, JalonColors.nightHigh.text);
    expect(vDay.ground, JalonColors.dayHigh.ground);
    expect(buildTheme().extension<JalonColors>()!.text, JalonColors.night.text);
  });
}
