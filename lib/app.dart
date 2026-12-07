import 'package:flutter/material.dart';

import 'l10n/gen/app_localizations.dart';
import 'state/items_controller.dart';
import 'state/papers_controller.dart';
import 'state/settings_controller.dart';
import 'ui/home_screen.dart';
import 'ui/theme.dart';

/// Racine de l'appli : thème, textes traduits, écran d'accueil.
class JalonApp extends StatelessWidget {
  const JalonApp({super.key, required this.items, this.settings, this.papers});

  final ItemsController items;

  /// Réglages de l'appli ; sans eux, le thème suit le téléphone.
  final SettingsController? settings;

  /// Dossiers de papiers ; sans eux, l'accueil n'offre pas l'écran des papiers.
  final PapersController? papers;

  @override
  Widget build(BuildContext pContext) => ListenableBuilder(
    listenable: settings ?? Listenable.merge(const []),
    builder: (pBuilderContext, _) => MaterialApp(
      onGenerateTitle: (pTitleContext) => AppLocalizations.of(pTitleContext).appTitle,
      // Sombre (Roue) la nuit et clair le jour tant qu'on ne choisit pas : voir les réglages
      theme: buildTheme(pBrightness: Brightness.light),
      darkTheme: buildTheme(),
      themeMode: settings?.themeMode ?? ThemeMode.system,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: HomeScreen(items: items, settings: settings, papers: papers),
    ),
  );
}
