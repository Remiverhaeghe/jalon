import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/state/statements_lock_store.dart';
import 'package:jalon/storage/biometrics.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/lock_gate.dart';
import 'package:jalon/ui/security_sheet.dart';
import 'package:jalon/ui/statements_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

Future<SettingsController> settingsWithPin() async {
  final vSettings = SettingsController(MemorySettingsStore(), pinIterations: 1000);
  await vSettings.setPin('4821');

  return vSettings;
}

void main() {
  testWidgets('sans code, l\'appli s\'ouvre directement', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore(), pinIterations: 1000);
    await pTester.pumpWidget(
      localized(LockGate(settings: vSettings, child: const Text('Contenu'))),
    );

    expect(find.text('Contenu'), findsOneWidget);
  });

  testWidgets('avec un code, l\'écran du code garde le contenu, un bon code l\'ouvre', (
    pTester,
  ) async {
    final vSettings = await settingsWithPin();
    await pTester.pumpWidget(
      localized(LockGate(settings: vSettings, child: const Text('Contenu'))),
    );

    expect(find.text('Contenu'), findsNothing);
    expect(find.text('Jalon est verrouillé'), findsOneWidget);

    await pTester.enterText(find.byKey(const Key('lock-pin')), '4821');
    await pTester.tap(find.byKey(const Key('lock-open')));
    await pTester.pumpAndSettle();

    expect(find.text('Contenu'), findsOneWidget);
  });

  testWidgets('un mauvais code est refusé et le dit', (pTester) async {
    final vSettings = await settingsWithPin();
    await pTester.pumpWidget(
      localized(LockGate(settings: vSettings, child: const Text('Contenu'))),
    );

    await pTester.enterText(find.byKey(const Key('lock-pin')), '0000');
    await pTester.tap(find.byKey(const Key('lock-open')));
    await pTester.pumpAndSettle();

    expect(find.text('Code incorrect'), findsOneWidget);
    expect(find.text('Contenu'), findsNothing);
  });

  testWidgets('après cinq échecs, le champ s\'arrête et indique l\'attente', (pTester) async {
    final vSettings = await settingsWithPin();
    await pTester.pumpWidget(
      localized(LockGate(settings: vSettings, child: const Text('Contenu'))),
    );

    for (var vTry = 0; vTry < 5; vTry++) {
      await pTester.enterText(find.byKey(const Key('lock-pin')), '0000');
      await pTester.tap(find.byKey(const Key('lock-open')));
      await pTester.pump();
      await pTester.pump();
    }

    expect(find.textContaining('Trop d\'essais'), findsOneWidget);
    expect(pTester.widget<TextField>(find.byKey(const Key('lock-pin'))).enabled, isFalse);

    // Laisse le minuteur de l'attente se terminer avant la fin du test
    await pTester.pumpWidget(const SizedBox());
  });

  testWidgets('une absence de plus d\'une minute referme l\'appli, une courte non', (
    pTester,
  ) async {
    final vSettings = await settingsWithPin();
    var vNow = DateTime(2026, 12, 7, 10);
    await pTester.pumpWidget(
      localized(LockGate(settings: vSettings, clock: () => vNow, child: const Text('Contenu'))),
    );
    await pTester.enterText(find.byKey(const Key('lock-pin')), '4821');
    await pTester.tap(find.byKey(const Key('lock-open')));
    await pTester.pumpAndSettle();

    pTester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    vNow = vNow.add(const Duration(seconds: 20));
    pTester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await pTester.pump();
    expect(find.text('Contenu'), findsOneWidget);

    pTester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    vNow = vNow.add(const Duration(minutes: 2));
    pTester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await pTester.pump();
    expect(find.text('Contenu'), findsNothing);
    expect(find.text('Jalon est verrouillé'), findsOneWidget);
  });

  testWidgets('hors de l\'appli, un rideau cache le contenu, et il part au retour', (
    pTester,
  ) async {
    final vSettings = await settingsWithPin();
    await pTester.pumpWidget(
      localized(LockGate(settings: vSettings, child: const Text('Contenu'))),
    );
    await pTester.enterText(find.byKey(const Key('lock-pin')), '4821');
    await pTester.tap(find.byKey(const Key('lock-open')));
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('lock-curtain')), findsNothing);

    pTester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await pTester.pump();
    expect(find.byKey(const Key('lock-curtain')), findsOneWidget);

    pTester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await pTester.pump();
    expect(find.byKey(const Key('lock-curtain')), findsNothing);
    expect(find.text('Contenu'), findsOneWidget);
  });

  testWidgets('sans code, aucun rideau', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore(), pinIterations: 1000);
    await vSettings.load();
    await pTester.pumpWidget(
      localized(LockGate(settings: vSettings, child: const Text('Contenu'))),
    );

    pTester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await pTester.pump();

    expect(find.byKey(const Key('lock-curtain')), findsNothing);
    expect(find.text('Contenu'), findsOneWidget);
  });

  testWidgets('le délai réglé décide du verrouillage : tout de suite, ou 15 minutes', (
    pTester,
  ) async {
    final vSettings = await settingsWithPin();
    var vNow = DateTime(2026, 12, 7, 10);
    await pTester.pumpWidget(
      localized(LockGate(settings: vSettings, clock: () => vNow, child: const Text('Contenu'))),
    );
    await pTester.enterText(find.byKey(const Key('lock-pin')), '4821');
    await pTester.tap(find.byKey(const Key('lock-open')));
    await pTester.pumpAndSettle();

    await vSettings.setLockMinutes(15);
    pTester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    vNow = vNow.add(const Duration(minutes: 10));
    pTester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await pTester.pump();
    expect(find.text('Jalon est verrouillé'), findsNothing);

    await vSettings.setLockMinutes(0);
    pTester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    pTester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await pTester.pump();
    expect(find.text('Jalon est verrouillé'), findsOneWidget);
  });

  test('le délai refuse une valeur hors de la liste et se garde', () async {
    final vStore = MemorySettingsStore();
    final vSettings = SettingsController(vStore, pinIterations: 1000);
    await vSettings.load();

    expect(vSettings.lockMinutes, 1);
    await vSettings.setLockMinutes(7);
    expect(vSettings.lockMinutes, 1);
    await vSettings.setLockMinutes(5);

    final vAgain = SettingsController(vStore, pinIterations: 1000);
    await vAgain.load();
    expect(vAgain.lockMinutes, 5);
  });

  testWidgets('la feuille du verrou définit un code, puis le retire avec le bon code', (
    pTester,
  ) async {
    final vSettings = SettingsController(MemorySettingsStore(), pinIterations: 1000);
    await pTester.pumpWidget(
      localized(
        Builder(
          builder: (pContext) => TextButton(
            onPressed: () => showSecuritySheet(pContext, vSettings),
            child: const Text('Ouvrir'),
          ),
        ),
      ),
    );
    await pTester.tap(find.text('Ouvrir'));
    await pTester.pumpAndSettle();

    await pTester.tap(find.byKey(const Key('pin-set')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('pin-new')), '4821');
    await pTester.enterText(find.byKey(const Key('pin-confirm')), '4822');
    await pTester.tap(find.byKey(const Key('pin-save')));
    await pTester.pumpAndSettle();
    expect(find.text('Les deux codes ne sont pas les mêmes'), findsOneWidget);

    await pTester.enterText(find.byKey(const Key('pin-confirm')), '4821');
    await pTester.tap(find.byKey(const Key('pin-save')));
    await pTester.pumpAndSettle();
    expect(vSettings.hasPin, isTrue);

    await pTester.tap(find.byKey(const Key('pin-clear')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('pin-current')), '0000');
    await pTester.tap(find.byKey(const Key('pin-remove-ok')));
    await pTester.pumpAndSettle();
    expect(find.text('Code incorrect'), findsOneWidget);
    expect(vSettings.hasPin, isTrue);

    await pTester.enterText(find.byKey(const Key('pin-current')), '4821');
    await pTester.tap(find.byKey(const Key('pin-remove-ok')));
    await pTester.pumpAndSettle();
    expect(vSettings.hasPin, isFalse);
  });

  testWidgets('un code trop court est refusé par la feuille', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore(), pinIterations: 1000);
    await pTester.pumpWidget(
      localized(
        Builder(
          builder: (pContext) => TextButton(
            onPressed: () => showSecuritySheet(pContext, vSettings),
            child: const Text('Ouvrir'),
          ),
        ),
      ),
    );
    await pTester.tap(find.text('Ouvrir'));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('pin-set')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('pin-new')), '12');
    await pTester.enterText(find.byKey(const Key('pin-confirm')), '12');
    await pTester.tap(find.byKey(const Key('pin-save')));
    await pTester.pumpAndSettle();

    expect(find.text('Le code doit avoir de 4 à 8 chiffres'), findsOneWidget);
    expect(vSettings.hasPin, isFalse);
  });

  group('empreinte', () {
    Future<SettingsController> withFingerprint(FakeBiometrics pReader) async {
      final vSettings = SettingsController(
        MemorySettingsStore(),
        pinIterations: 1000,
        biometrics: pReader,
      );
      await vSettings.load();
      await vSettings.setPin('4821');
      await vSettings.setFingerprint(true, 'raison');
      pReader.asked.clear();

      return vSettings;
    }

    testWidgets('elle est proposée dès l\'ouverture et ouvre l\'appli', (pTester) async {
      final vReader = FakeBiometrics();
      final vSettings = await withFingerprint(vReader);
      await pTester.pumpWidget(
        localized(LockGate(settings: vSettings, child: const Text('Contenu'))),
      );
      await pTester.pumpAndSettle();

      expect(vReader.asked, ['Ouvrir Jalon avec votre empreinte']);
      expect(find.text('Contenu'), findsOneWidget);
    });

    testWidgets('refusée, le code reste possible et le bouton relance l\'empreinte', (
      pTester,
    ) async {
      final vReader = FakeBiometrics();
      final vSettings = await withFingerprint(vReader);
      vReader.ok = false;
      await pTester.pumpWidget(
        localized(LockGate(settings: vSettings, child: const Text('Contenu'))),
      );
      await pTester.pumpAndSettle();

      expect(find.text('Contenu'), findsNothing);
      expect(find.byKey(const Key('lock-fingerprint')), findsOneWidget);

      vReader.ok = true;
      await pTester.tap(find.byKey(const Key('lock-fingerprint')));
      await pTester.pumpAndSettle();

      expect(find.text('Contenu'), findsOneWidget);
    });

    testWidgets('la feuille du verrou propose l\'interrupteur seulement avec un lecteur', (
      pTester,
    ) async {
      final vReader = FakeBiometrics();
      final vSettings = SettingsController(
        MemorySettingsStore(),
        pinIterations: 1000,
        biometrics: vReader,
      );
      await vSettings.load();
      await vSettings.setPin('4821');
      await pTester.pumpWidget(
        localized(
          Builder(
            builder: (pContext) => TextButton(
              onPressed: () => showSecuritySheet(pContext, vSettings),
              child: const Text('Ouvrir'),
            ),
          ),
        ),
      );
      await pTester.tap(find.text('Ouvrir'));
      await pTester.pumpAndSettle();

      await pTester.tap(find.byKey(const Key('fingerprint-switch')));
      await pTester.pumpAndSettle();

      expect(vSettings.fingerprintOn, isTrue);
    });
  });

  testWidgets('les relevés verrouillés demandent le code à chaque ouverture', (pTester) async {
    final vSettings = await settingsWithPin();
    await vSettings.setLockStatements(pOn: true);
    final vItems = ItemsController(MemoryItemStore([]), clock: () => fixedNow);
    await vItems.load();
    await pTester.pumpWidget(
      localized(StatementsScreen(items: vItems, settings: vSettings, sealIterations: 1000)),
    );

    expect(find.byKey(const Key('lock-pin')), findsOneWidget);
    expect(find.text('Relevés'), findsNothing);

    await pTester.enterText(find.byKey(const Key('lock-pin')), '4821');
    await pTester.tap(find.byKey(const Key('lock-open')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('lock-pin')), findsNothing);
  });

  testWidgets('sans code d\'ouverture, le verrou des relevés ne fait rien', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore(), pinIterations: 1000);
    await vSettings.setLockStatements(pOn: true);

    expect(vSettings.lockStatements, isFalse);
  });
}
