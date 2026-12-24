@Tags(['captures'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/app.dart';
import 'package:jalon/logic/pc_bridge.dart';
import 'package:jalon/logic/weekly_send.dart';
import 'package:jalon/logic/people.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/pc_bridge_store.dart';
import 'package:jalon/storage/weekly_send_store.dart';
import 'package:jalon/ui/analysis_screen.dart';
import 'package:jalon/ui/backup_screen.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/people_screen.dart';
import 'package:jalon/ui/statements_screen.dart';
import 'package:jalon/ui/theme.dart';
import 'package:jalon/l10n/gen/app_localizations.dart';

import '../ui/backup_pc_test.dart' show MemoryPcLink;
import 'demo.dart';

/// Polices : Barlow de l'appli et Roboto, MaterialIcons du SDK. Sans elles, les tests dessinent
/// des carrés à la place du texte.
Future<void> _loadFonts() async {
  final vRoot = Platform.environment['FLUTTER_ROOT'];
  if (vRoot == null) {
    fail('FLUTTER_ROOT doit pointer vers le SDK Flutter pour charger les polices');
  }
  final vFiles = Directory(
    '$vRoot/bin/cache/artifacts/material_fonts',
  ).listSync().whereType<File>().toList();
  ByteData vRead(File pFile) => ByteData.sublistView(pFile.readAsBytesSync());
  bool vNamed(File pFile, String pStart) =>
      pFile.uri.pathSegments.last.toLowerCase().startsWith(pStart);

  final vRoboto = FontLoader('Roboto');
  for (final vFile in vFiles.where((pFile) => vNamed(pFile, 'roboto-'))) {
    vRoboto.addFont(Future.value(vRead(vFile)));
  }
  await vRoboto.load();
  final vIcons = FontLoader('MaterialIcons')
    ..addFont(
      Future.value(vRead(vFiles.firstWhere((pFile) => vNamed(pFile, 'materialicons-regular')))),
    );
  await vIcons.load();
  final vBarlow = FontLoader('Barlow');
  for (final vName in ['Regular', 'Medium', 'SemiBold', 'Italic']) {
    vBarlow.addFont(Future.value(vRead(File('assets/fonts/Barlow-$vName.ttf'))));
  }
  await vBarlow.load();
}

Future<void> _capture(String pName) =>
    expectLater(find.byType(MaterialApp), matchesGoldenFile('png/$pName.png'));

Future<void> _open(WidgetTester pTester, {ThemeMode pTheme = ThemeMode.dark}) async {
  // Écran de téléphone : 1080 × 2340 pixels, en français
  pTester.view.physicalSize = const Size(1080, 2340);
  pTester.view.devicePixelRatio = 3;
  pTester.platformDispatcher.localeTestValue = const Locale('fr');
  pTester.platformDispatcher.localesTestValue = const [Locale('fr')];
  addTearDown(pTester.view.reset);
  addTearDown(pTester.platformDispatcher.clearLocaleTestValue);
  addTearDown(pTester.platformDispatcher.clearLocalesTestValue);

  final vItems = ItemsController(MemoryItemStore(demoItems()), clock: () => demoNow);
  await vItems.load();
  // Aide du premier lancement déjà vue : elle cacherait l'accueil sur les captures
  final vSettings = SettingsController(
    MemorySettingsStore({'theme': pTheme.name, 'helpSeen': true}),
  );
  await vSettings.load();
  await pTester.pumpWidget(JalonApp(items: vItems, settings: vSettings));
  await pTester.pumpAndSettle();
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('accueil sombre', (pTester) async {
    await _open(pTester);

    await _capture('01-accueil');
  });

  testWidgets('accueil clair', (pTester) async {
    await _open(pTester, pTheme: ThemeMode.light);

    await _capture('02-accueil-clair');
  });

  testWidgets('fiche d\'un abonnement', (pTester) async {
    await _open(pTester);

    await pTester.scrollUntilVisible(
      find.text('Streaming vidéo'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await pTester.tap(find.text('Streaming vidéo').first);
    await pTester.pumpAndSettle();

    await _capture('03-abonnement');
  });

  testWidgets('fiche d\'un entretien au kilomètre', (pTester) async {
    await _open(pTester);

    await pTester.scrollUntilVisible(
      find.text('Vidange'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await pTester.tap(find.text('Vidange').first);
    await pTester.pumpAndSettle();

    await _capture('04-entretien');
  });

  testWidgets('économie d\'un abonnement résilié', (pTester) async {
    await _open(pTester);

    await pTester.scrollUntilVisible(
      find.text('Abonnement de sport'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await pTester.tap(find.text('Abonnement de sport'));
    await pTester.pumpAndSettle();

    await _capture('05-economie');
  });

  testWidgets('calendrier', (pTester) async {
    await _open(pTester);

    await pTester.tap(find.byTooltip('Calendrier'));
    await pTester.pumpAndSettle();

    await _capture('06-calendrier');
  });

  testWidgets('relevés de compte', (pTester) async {
    pTester.view.physicalSize = const Size(1080, 2340);
    pTester.view.devicePixelRatio = 3;
    addTearDown(pTester.view.reset);
    final vItems = ItemsController(MemoryItemStore(demoItems()), clock: () => demoNow);
    await vItems.load();
    await pTester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        locale: const Locale('fr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: StatementsScreen(
          items: vItems,
          pickFiles: () async => [Uint8List.fromList(utf8.encode(demoStatementCsv()))],
        ),
      ),
    );
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();

    await _capture('07-releves');
  });

  testWidgets('récupérer du PC', (pTester) async {
    pTester.view.physicalSize = const Size(1080, 2340);
    pTester.view.devicePixelRatio = 3;
    addTearDown(pTester.view.reset);
    final vItems = ItemsController(MemoryItemStore(demoItems()), clock: () => demoNow);
    await vItems.load();
    final vLink = MemoryPcLink()
      ..box['releve-novembre.csv'] = demoStatementCsv()
      ..box['releve-decembre.csv'] = demoStatementCsv();
    await pTester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        locale: const Locale('fr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: StatementsScreen(
          items: vItems,
          pcBridge: MemoryPcBridgeStore(
            const PcBridge(host: '192.168.1.20', token: 'jeton-fictif'),
          ),
          pcLink: vLink,
        ),
      ),
    );
    await pTester.tap(find.byKey(const Key('statements-pc-check')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('statements-from-pc')));
    await pTester.pumpAndSettle();

    await _capture('09-recuperer-pc');
  });

  testWidgets('analyses avec la roue de l\'année', (pTester) async {
    pTester.view.physicalSize = const Size(1080, 2340);
    pTester.view.devicePixelRatio = 3;
    addTearDown(pTester.view.reset);
    final vItems = ItemsController(MemoryItemStore(demoItems()), clock: () => demoNow);
    await vItems.load();
    await pTester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        locale: const Locale('fr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: AnalysisScreen(items: vItems, settings: SettingsController(MemorySettingsStore())),
      ),
    );
    await pTester.pumpAndSettle();

    await _capture('10-analyses-roue');
  });

  testWidgets('sauvegarde avec le rond d\'envoi au PC', (pTester) async {
    pTester.view.physicalSize = const Size(1080, 2340);
    pTester.view.devicePixelRatio = 3;
    addTearDown(pTester.view.reset);
    final vItems = ItemsController(MemoryItemStore(demoItems()), clock: () => demoNow);
    await vItems.load();
    await pTester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        locale: const Locale('fr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BackupScreen(
          items: vItems,
          pcBridge: MemoryPcBridgeStore(
            const PcBridge(host: '192.168.1.20', token: 'jeton-fictif'),
          ),
          weeklySend: MemoryWeeklySendStore(
            WeeklySend(
              enabled: true,
              publicKey: 'cle',
              lastSent: demoNow.subtract(const Duration(days: 2)),
            ),
          ),
        ),
      ),
    );
    await pTester.pumpAndSettle();
    await pTester.dragUntilVisible(
      find.byKey(const Key('weekly-send')),
      find.byType(Scrollable).first,
      const Offset(0, -300),
    );
    await pTester.pumpAndSettle();

    await _capture('11-sauvegarde-pc');
  });

  testWidgets('contacts', (pTester) async {
    pTester.view.physicalSize = const Size(1080, 2340);
    pTester.view.devicePixelRatio = 3;
    addTearDown(pTester.view.reset);
    final vSettings = SettingsController(
      MemorySettingsStore({
        'people': peopleToJson([
          Person(
            id: 'a',
            role: PersonRole.concerned,
            lastName: 'Fictif',
            firstName: 'Marc',
            birthDate: DateTime(1980, 4, 3),
            address: '12 rue des Lilas, 69000 Lyon',
            mobile: '06 00 00 00 00',
            email: 'marc@demo.test',
          ),
          const Person(
            id: 'b',
            role: PersonRole.family,
            lastName: 'Exemple',
            firstName: 'Anne',
            mobile: '06 11 11 11 11',
          ),
          const Person(id: 'c', role: PersonRole.friend, lastName: 'Demo', firstName: 'Léa'),
        ]),
      }),
    );
    await vSettings.load();
    await pTester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        locale: const Locale('fr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: PeopleScreen(settings: vSettings),
      ),
    );
    await pTester.pumpAndSettle();

    await _capture('08-contacts');
  });
}
