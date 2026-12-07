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
    theme: buildTheme(),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: HomeScreen(items: items),
  );
}
