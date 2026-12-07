import 'package:flutter/material.dart';

import 'l10n/gen/app_localizations.dart';
import 'state/items_controller.dart';
import 'ui/home_screen.dart';
import 'ui/theme.dart';

/// Racine de l'appli : thème, textes traduits, écran d'accueil.
class JalonApp extends StatelessWidget {
  const JalonApp({super.key, required this.items});

  final ItemsController items;

  @override
  Widget build(BuildContext pContext) => MaterialApp(
    onGenerateTitle: (pTitleContext) => AppLocalizations.of(pTitleContext).appTitle,
    // Le thème suit celui du téléphone : sombre (Roue) la nuit, clair le jour
    theme: buildTheme(pBrightness: Brightness.light),
    darkTheme: buildTheme(),
    themeMode: ThemeMode.system,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: HomeScreen(items: items),
  );
}
