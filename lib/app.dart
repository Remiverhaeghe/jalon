import 'package:flutter/material.dart';

import 'l10n/gen/app_localizations.dart';
import 'logic/crash_log.dart';
import 'state/items_controller.dart';
import 'state/papers_controller.dart';
import 'state/settings_controller.dart';
import 'storage/pc_bridge_store.dart';
import 'storage/share_inbox.dart';
import 'storage/weekly_send_store.dart';
import 'ui/main_shell.dart';
import 'ui/lock_gate.dart';
import 'ui/share_listener.dart';
import 'ui/theme.dart';
import 'ui/trace_observer.dart';

/// Racine de l'appli : thème, textes traduits, écran d'accueil.
class JalonApp extends StatelessWidget {
  const JalonApp({
    super.key,
    required this.items,
    this.settings,
    this.papers,
    this.crashLog,
    this.pcBridge,
    this.weeklySend,
    this.shareInbox,
    this.askName = false,
  });

  final ItemsController items;

  /// Pose « Qui es-tu ? » à la première ouverture (activé par `main`, pas en démonstration).
  final bool askName;

  /// Réglages de l'appli ; sans eux, le thème suit le téléphone.
  final SettingsController? settings;

  /// Dossiers de papiers ; sans eux, l'accueil n'offre pas l'écran des papiers.
  final PapersController? papers;

  /// Journal local des plantages, partageable depuis l'écran de sauvegarde.
  final CrashLog? crashLog;

  /// Réglage du dépôt sur le PC ; absent sur la version web.
  final PcBridgeStore? pcBridge;
  final WeeklySendStore? weeklySend;

  /// Boîte des partages venus d'une autre appli ; absente sur la version web.
  final ShareInbox? shareInbox;

  /// Derrière le code d'ouverture quand les réglages en ont un.
  Widget _guarded(Widget pChild) {
    final vSettings = settings;

    return vSettings == null ? pChild : LockGate(settings: vSettings, child: pChild);
  }

  /// Reprend les partages d'une autre appli quand la boîte existe.
  Widget _shared(Widget pChild) {
    final vInbox = shareInbox;

    return vInbox == null
        ? pChild
        : ShareListener(inbox: vInbox, items: items, settings: settings, child: pChild);
  }

  @override
  Widget build(BuildContext pContext) => ListenableBuilder(
    listenable: settings ?? Listenable.merge(const []),
    builder: (pBuilderContext, _) => MaterialApp(
      debugShowCheckedModeBanner: false,
      navigatorObservers: [TraceObserver()],
      onGenerateTitle: (pTitleContext) => AppLocalizations.of(pTitleContext).appTitle,
      // Sombre (Roue) la nuit et clair le jour tant qu'on ne choisit pas : voir les réglages
      theme: buildTheme(pBrightness: Brightness.light),
      darkTheme: buildTheme(),
      highContrastTheme: buildTheme(pBrightness: Brightness.light, pHighContrast: true),
      highContrastDarkTheme: buildTheme(pHighContrast: true),
      themeMode: settings?.themeMode ?? ThemeMode.system,
      locale: switch (settings?.language) {
        'fr' => const Locale('fr'),
        'en' => const Locale('en'),
        _ => null,
      },
      // La taille choisie s'ajoute à celle que le téléphone impose déjà
      builder: (pMediaContext, pChild) {
        final vScale = settings?.textScale ?? 1;
        final vMedia = MediaQuery.of(pMediaContext);

        return MediaQuery(
          data: vMedia.copyWith(textScaler: TextScaler.linear(vMedia.textScaler.scale(1) * vScale)),
          child: pChild ?? const SizedBox.shrink(),
        );
      },
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: _guarded(
        _shared(
          MainShell(
            items: items,
            settings: settings,
            papers: papers,
            crashLog: crashLog,
            pcBridge: pcBridge,
            weeklySend: weeklySend,
            askName: askName,
          ),
        ),
      ),
    ),
  );
}
