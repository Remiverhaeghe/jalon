import 'package:flutter/material.dart';

/// Palette de Jalon, direction « Roue » : bleu nuit pour le fond, laiton pour les abonnements,
/// turquoise pour l'entretien, bleu ciel pour les garanties. La famille se lit aussi à la forme
/// (rond, losange, carré) et au mot, jamais à la couleur seule.
@immutable
class JalonColors extends ThemeExtension<JalonColors> {
  const JalonColors({
    required this.ground,
    required this.surface,
    required this.track,
    required this.text,
    required this.muted,
    required this.subscription,
    required this.upkeep,
    required this.warranty,
  });

  /// Fond de l'écran.
  final Color ground;

  /// Cartes et barres posées sur le fond.
  final Color surface;

  /// Anneau du cadran, sous les échéances.
  final Color track;

  /// Texte principal.
  final Color text;

  /// Texte secondaire.
  final Color muted;

  /// Abonnements et contrats.
  final Color subscription;

  /// Entretien qui revient.
  final Color upkeep;

  /// Garanties.
  final Color warranty;

  static const night = JalonColors(
    ground: Color(0xFF0F1B2D),
    surface: Color(0xFF17263D),
    track: Color(0xFF22344F),
    text: Color(0xFFEAF0F7),
    muted: Color(0xFFA3B3C8),
    subscription: Color(0xFFE0B24A),
    upkeep: Color(0xFF44C2B2),
    warranty: Color(0xFF8EB8FF),
  );

  /// Variante de jour, mêmes familles en teintes plus sombres pour rester lisibles sur fond clair.
  static const day = JalonColors(
    ground: Color(0xFFF6F8FB),
    surface: Color(0xFFFFFFFF),
    track: Color(0xFFD6DEEA),
    text: Color(0xFF15202F),
    muted: Color(0xFF52627A),
    subscription: Color(0xFF8A6A00),
    upkeep: Color(0xFF0F7F73),
    warranty: Color(0xFF2F5FB8),
  );

  /// Nuit à fort contraste : texte blanc, fond plus noir, familles plus claires.
  static const nightHigh = JalonColors(
    ground: Color(0xFF000814),
    surface: Color(0xFF0F1B2D),
    track: Color(0xFF4A6087),
    text: Color(0xFFFFFFFF),
    muted: Color(0xFFDCE5F2),
    subscription: Color(0xFFFFD36B),
    upkeep: Color(0xFF6BE8D6),
    warranty: Color(0xFFB5D2FF),
  );

  /// Jour à fort contraste : texte noir, fond blanc, familles plus sombres.
  static const dayHigh = JalonColors(
    ground: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    track: Color(0xFF8795AB),
    text: Color(0xFF000000),
    muted: Color(0xFF2B374A),
    subscription: Color(0xFF5E4700),
    upkeep: Color(0xFF004F46),
    warranty: Color(0xFF15397A),
  );

  static JalonColors of(BuildContext pContext) => Theme.of(pContext).extension<JalonColors>()!;

  @override
  JalonColors copyWith({
    Color? ground,
    Color? surface,
    Color? track,
    Color? text,
    Color? muted,
    Color? subscription,
    Color? upkeep,
    Color? warranty,
  }) => JalonColors(
    ground: ground ?? this.ground,
    surface: surface ?? this.surface,
    track: track ?? this.track,
    text: text ?? this.text,
    muted: muted ?? this.muted,
    subscription: subscription ?? this.subscription,
    upkeep: upkeep ?? this.upkeep,
    warranty: warranty ?? this.warranty,
  );

  @override
  JalonColors lerp(JalonColors? pOther, double pT) {
    if (pOther == null) {
      return this;
    }

    return JalonColors(
      ground: Color.lerp(ground, pOther.ground, pT)!,
      surface: Color.lerp(surface, pOther.surface, pT)!,
      track: Color.lerp(track, pOther.track, pT)!,
      text: Color.lerp(text, pOther.text, pT)!,
      muted: Color.lerp(muted, pOther.muted, pT)!,
      subscription: Color.lerp(subscription, pOther.subscription, pT)!,
      upkeep: Color.lerp(upkeep, pOther.upkeep, pT)!,
      warranty: Color.lerp(warranty, pOther.warranty, pT)!,
    );
  }
}

/// Police de l'appli, embarquée (assets/fonts).
const bodyFont = 'Barlow';

/// Thème de l'appli : sombre par défaut, ou clair avec [Brightness.light]. [pHighContrast] suit le
/// réglage « texte à contraste élevé » du téléphone.
ThemeData buildTheme({Brightness pBrightness = Brightness.dark, bool pHighContrast = false}) {
  final vDark = pBrightness == Brightness.dark;
  final vColors = switch ((vDark, pHighContrast)) {
    (true, false) => JalonColors.night,
    (false, false) => JalonColors.day,
    (true, true) => JalonColors.nightHigh,
    (false, true) => JalonColors.dayHigh,
  };
  final vScheme = ColorScheme.fromSeed(
    seedColor: vColors.subscription,
    brightness: pBrightness,
  ).copyWith(surface: vColors.ground, onSurface: vColors.text, primary: vColors.subscription);

  return ThemeData(
    useMaterial3: true,
    fontFamily: bodyFont,
    colorScheme: vScheme,
    scaffoldBackgroundColor: vColors.ground,
    appBarTheme: AppBarTheme(
      backgroundColor: vColors.ground,
      foregroundColor: vColors.text,
      elevation: 0,
    ),
    extensions: [vColors],
  );
}
