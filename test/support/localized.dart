import 'package:flutter/material.dart';
import 'package:jalon/l10n/gen/app_localizations.dart';
import 'package:jalon/ui/theme.dart';

/// Enveloppe un widget dans le thème et les textes de l'appli, en français.
Widget localized(Widget pChild) => MaterialApp(
  theme: buildTheme(),
  locale: const Locale('fr'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: pChild,
);
