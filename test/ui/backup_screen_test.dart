import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/backup.dart';
import 'package:jalon/logic/crash_log.dart';
import 'package:jalon/logic/secret_box.dart';
import 'package:jalon/logic/people.dart';
import 'package:jalon/logic/vault.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/file_sharer.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/storage/text_clipboard.dart';
import 'package:jalon/ui/backup_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

Future<ItemsController> open(
  WidgetTester pTester,
  MemoryClipboard pClipboard, {
  FileSharer? pSharer,
  TextFilePicker? pPick,
  int pIterations = 1000,
  SettingsController? pSettings,
  CrashLog? pCrashLog,
}) async {
  final vItems = ItemsController(MemoryItemStore([sampleSubscription()]), clock: () => fixedNow);
  await vItems.load();
  // Écran haut : tous les boutons sont construits, sans défilement
  pTester.view.physicalSize = const Size(800, 3200);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await pTester.pumpWidget(
    localized(
      BackupScreen(
        items: vItems,
        clipboard: pClipboard,
        sharer: pSharer ?? MemoryFileSharer(),
        pickFile: pPick ?? (() async => null),
        sealIterations: pIterations,
        settings: pSettings,
        crashLog: pCrashLog,
      ),
    ),
  );

  return vItems;
}

void main() {
  testWidgets('copier met la sauvegarde dans le presse-papiers et le dit', (pTester) async {
    final vClipboard = MemoryClipboard();
    await open(pTester, vClipboard);

    await pTester.tap(find.text('Copier la sauvegarde'));
    await pTester.pumpAndSettle();

    expect(importBackup(vClipboard.text!)!.single.id, 'a');
    expect(find.text('Sauvegarde copiée : 1 élément'), findsOneWidget);
  });

  testWidgets('restaurer refuse un presse-papiers qui n\'est pas une sauvegarde', (pTester) async {
    final vItems = await open(pTester, MemoryClipboard('autre chose'));

    await pTester.tap(find.text('Restaurer depuis le presse-papiers'));
    await pTester.pumpAndSettle();

    expect(find.text('Ce texte n\'est pas une sauvegarde Jalon.'), findsOneWidget);
    expect(vItems.items, hasLength(1));
  });

  testWidgets('restaurer refuse un presse-papiers vide', (pTester) async {
    await open(pTester, MemoryClipboard());

    await pTester.tap(find.text('Restaurer depuis le presse-papiers'));
    await pTester.pumpAndSettle();

    expect(find.text('Ce texte n\'est pas une sauvegarde Jalon.'), findsOneWidget);
  });

  testWidgets('restaurer demande confirmation puis remplace les données', (pTester) async {
    final vClipboard = MemoryClipboard(exportBackup([sampleWarranty(), sampleUpkeep()], fixedNow));
    final vItems = await open(pTester, vClipboard);

    await pTester.tap(find.text('Restaurer depuis le presse-papiers'));
    await pTester.pumpAndSettle();
    expect(find.text('Remplacer les données ?'), findsOneWidget);
    expect(find.byKey(const Key('restore-preview')), findsOneWidget);
    expect(find.textContaining('Avant : 1 éléments'), findsOneWidget);
    expect(find.textContaining('Après : 2 éléments'), findsOneWidget);
    await pTester.tap(find.widgetWithText(FilledButton, 'Restaurer depuis le presse-papiers'));
    await pTester.pumpAndSettle();

    expect(vItems.items.map((pItem) => pItem.id), ['w', 'u']);
    expect(find.text('Restauré : 2 éléments'), findsOneWidget);
  });

  testWidgets('copier en CSV met le tableur dans le presse-papiers', (pTester) async {
    final vClipboard = MemoryClipboard();
    await open(pTester, vClipboard);

    await pTester.tap(find.text('Copier en tableur (CSV)'));
    await pTester.pump();

    expect(vClipboard.text, startsWith('famille;nom;'));
    expect(find.text('Tableur copié : 1 élément'), findsOneWidget);
  });

  testWidgets('annuler la restauration garde les données', (pTester) async {
    final vClipboard = MemoryClipboard(exportBackup([sampleWarranty()], fixedNow));
    final vItems = await open(pTester, vClipboard);

    await pTester.tap(find.text('Restaurer depuis le presse-papiers'));
    await pTester.pumpAndSettle();
    await pTester.tap(find.text('Annuler'));
    await pTester.pumpAndSettle();

    expect(vItems.items.single.id, 'a');
  });

  testWidgets('la sauvegarde chiffrée demande un mot de passe assez long', (pTester) async {
    final vSharer = MemoryFileSharer();
    await open(pTester, MemoryClipboard(), pSharer: vSharer);

    await pTester.tap(find.byKey(const Key('backup-sealed')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('passphrase')), 'court');
    await pTester.tap(find.byKey(const Key('passphrase-ok')));
    await pTester.pumpAndSettle();

    expect(find.text('Le mot de passe doit avoir 8 caractères au moins'), findsOneWidget);
    expect(vSharer.shared, isEmpty);
  });

  testWidgets('la sauvegarde chiffrée se relit avec le bon mot de passe seulement', (
    pTester,
  ) async {
    final vSharer = MemoryFileSharer();
    await open(pTester, MemoryClipboard(), pSharer: vSharer);
    await pTester.tap(find.byKey(const Key('backup-sealed')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('passphrase')), 'mot de passe fictif');
    await pTester.tap(find.byKey(const Key('passphrase-ok')));
    await pTester.pumpAndSettle();

    final vFile = vSharer.shared.single;
    expect(vFile.name, 'jalon-sauvegarde-chiffree.json');
    expect(isSealed(vFile.content), isTrue);
    expect(vFile.content, isNot(contains('Streaming test')));

    final vItems = await open(pTester, MemoryClipboard(vFile.content));
    await pTester.tap(find.text('Restaurer depuis le presse-papiers'));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('passphrase')), 'mauvais mot de passe');
    await pTester.tap(find.byKey(const Key('passphrase-ok')));
    await pTester.pumpAndSettle();
    expect(find.text('Mot de passe ou clé incorrect, ou fichier abîmé'), findsOneWidget);
    expect(vItems.items.single.id, 'a');

    await pTester.tap(find.text('Restaurer depuis le presse-papiers'));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('passphrase')), 'mot de passe fictif');
    await pTester.tap(find.byKey(const Key('passphrase-ok')));
    await pTester.pumpAndSettle();
    expect(find.text('Remplacer les données ?'), findsOneWidget);
  });

  testWidgets('la sauvegarde chiffrée emporte proches, coffre et dossiers, jamais le code', (
    pTester,
  ) async {
    final vSharer = MemoryFileSharer();
    final vSource = SettingsController(MemorySettingsStore(), pinIterations: 1000);
    await vSource.setPerson(
      const Person(id: 'p1', role: PersonRole.parent, lastName: 'Exemple', firstName: 'Alex'),
    );
    await vSource.setVaultEntry(const VaultEntry(id: 'v1', label: 'Mutuelle', value: '123456'));
    await vSource.setFormAnswers('mdph', {'applicant.last': 'EXEMPLE'});
    await vSource.setPin('1234');
    await open(pTester, MemoryClipboard(), pSharer: vSharer, pSettings: vSource);
    await pTester.tap(find.byKey(const Key('backup-sealed')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('passphrase')), 'mot de passe fictif');
    await pTester.tap(find.byKey(const Key('passphrase-ok')));
    await pTester.pumpAndSettle();
    final vFile = vSharer.shared.single;
    expect(vFile.content, isNot(contains('123456')));

    final vTarget = SettingsController(MemorySettingsStore());
    await open(pTester, MemoryClipboard(vFile.content), pSettings: vTarget);
    await pTester.tap(find.text('Restaurer depuis le presse-papiers'));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('passphrase')), 'mot de passe fictif');
    await pTester.tap(find.byKey(const Key('passphrase-ok')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.widgetWithText(FilledButton, 'Restaurer depuis le presse-papiers'));
    await pTester.pumpAndSettle();

    expect(vTarget.people.single.lastName, 'Exemple');
    expect(vTarget.vault.single.value, '123456');
    expect(vTarget.formAnswers('mdph')['applicant.last'], 'EXEMPLE');
    expect(vTarget.hasPin, isFalse);
  });

  test('le presse-papiers en mémoire garde ce qu\'on y écrit', () async {
    final vClipboard = MemoryClipboard();

    await vClipboard.write('texte');

    expect(await vClipboard.read(), 'texte');
  });

  testWidgets('l\'agenda part en fichier .ics avec les échéances en français', (pTester) async {
    final vSharer = MemoryFileSharer();
    await open(pTester, MemoryClipboard(), pSharer: vSharer);

    await pTester.tap(find.text('Envoyer vers l\'agenda (.ics)'));
    await pTester.pumpAndSettle();

    final vFile = vSharer.shared.single;
    expect(vFile.name, 'jalon.ics');
    expect(vFile.mime, 'text/calendar');
    expect(vFile.content, contains('SUMMARY:Streaming test : renouvellement'));
    expect(vFile.content, contains('DTSTART;VALUE=DATE:20261220'));
  });

  testWidgets('la sauvegarde part en fichier JSON qu\'on peut relire', (pTester) async {
    final vSharer = MemoryFileSharer();
    await open(pTester, MemoryClipboard(), pSharer: vSharer);

    await pTester.tap(find.text('Envoyer la sauvegarde en fichier'));
    await pTester.pumpAndSettle();

    final vFile = vSharer.shared.single;
    expect(vFile.name, 'jalon-sauvegarde.json');
    expect(vFile.mime, 'application/json');
    expect(importBackup(vFile.content)!.single.id, 'a');
  });

  testWidgets('restaurer depuis un fichier remplace les données après confirmation', (
    pTester,
  ) async {
    final vBackup = exportBackup([sampleWarranty(pId: 'w2')], fixedNow);
    final vItems = await open(pTester, MemoryClipboard(), pPick: () async => vBackup);

    await pTester.tap(find.text('Restaurer depuis un fichier'));
    await pTester.pumpAndSettle();
    await pTester.tap(find.text('Restaurer depuis le presse-papiers').last);
    await pTester.pumpAndSettle();

    expect(vItems.items.single.id, 'w2');
    expect(find.text('Restauré : 1 élément'), findsOneWidget);
  });

  testWidgets('renoncer au choix du fichier ne change rien et n\'affiche rien', (pTester) async {
    final vItems = await open(pTester, MemoryClipboard());

    await pTester.tap(find.text('Restaurer depuis un fichier'));
    await pTester.pumpAndSettle();

    expect(vItems.items.single.id, 'a');
    expect(find.text('Ce texte n\'est pas une sauvegarde Jalon.'), findsNothing);
  });

  testWidgets('un fichier qui n\'est pas une sauvegarde est refusé', (pTester) async {
    final vItems = await open(pTester, MemoryClipboard(), pPick: () async => 'pas du json');

    await pTester.tap(find.text('Restaurer depuis un fichier'));
    await pTester.pumpAndSettle();

    expect(vItems.items.single.id, 'a');
    expect(find.text('Ce texte n\'est pas une sauvegarde Jalon.'), findsOneWidget);
  });

  testWidgets('la sauvegarde chiffrée emporte les pièces jointes et les remet à la restauration', (
    pTester,
  ) async {
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    final vSharer = MemoryFileSharer();
    final vSource = MemoryProofStore()..names.add('a-1.jpg');
    final vItems = ItemsController(
      MemoryItemStore([sampleSubscription().copyWith(proof: 'a-1.jpg')]),
      proofs: vSource,
      clock: () => fixedNow,
    );
    await vItems.load();
    await pTester.pumpWidget(
      localized(BackupScreen(items: vItems, sharer: vSharer, sealIterations: 1000)),
    );
    await pTester.tap(find.byKey(const Key('backup-sealed')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('passphrase')), 'mot de passe fictif');
    await pTester.tap(find.byKey(const Key('passphrase-ok')));
    await pTester.pumpAndSettle();

    final vTarget = MemoryProofStore();
    final vOther = ItemsController(MemoryItemStore([]), proofs: vTarget, clock: () => fixedNow);
    await vOther.load();
    await pTester.pumpWidget(
      localized(
        BackupScreen(
          items: vOther,
          clipboard: MemoryClipboard(vSharer.shared.single.content),
          sealIterations: 1000,
        ),
      ),
    );
    await pTester.tap(find.text('Restaurer depuis le presse-papiers'));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('passphrase')), 'mot de passe fictif');
    await pTester.tap(find.byKey(const Key('passphrase-ok')));
    await pTester.pumpAndSettle();
    await pTester.tap(
      find.descendant(of: find.byType(AlertDialog), matching: find.byType(FilledButton)),
    );
    await pTester.pumpAndSettle();

    expect(vOther.items.single.proof, 'a-1.jpg');
    expect(vTarget.restored.keys, ['a-1.jpg']);
    expect(vTarget.restored['a-1.jpg'], isNotEmpty);
  });

  testWidgets('le récapitulatif part en texte avec coûts et échéances', (pTester) async {
    final vSharer = MemoryFileSharer();
    await open(pTester, MemoryClipboard(), pSharer: vSharer);

    await pTester.tap(find.byKey(const Key('backup-recap')));
    await pTester.pumpAndSettle();

    final vFile = vSharer.shared.single;
    expect(vFile.name, 'jalon-recapitulatif.txt');
    expect(vFile.mime, 'text/plain');
    expect(vFile.content, contains('Récapitulatif Jalon du'));
    expect(vFile.content, contains('Abonnements :'));
    expect(vFile.content, contains('Streaming test'));
  });

  testWidgets('le résumé du mois part en PDF avec les échéances du mois', (pTester) async {
    final vSharer = MemoryFileSharer();
    await open(pTester, MemoryClipboard(), pSharer: vSharer);

    await pTester.tap(find.byKey(const Key('backup-month-summary')));
    await pTester.pumpAndSettle();

    expect(vSharer.sharedBytes.single.name, 'jalon-mois-2026-12.pdf');
    expect(vSharer.sharedBytes.single.mime, 'application/pdf');
    expect(vSharer.sharedBytes.single.length, greaterThan(100));
  });

  testWidgets('la fiche du profil part en PDF avec les échéances et contrats', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    final vSharer = MemoryFileSharer();
    await open(pTester, MemoryClipboard(), pSharer: vSharer, pSettings: vSettings);

    await pTester.tap(find.byKey(const Key('backup-profile-sheet')));
    await pTester.pumpAndSettle();

    expect(vSharer.sharedBytes.single.name, 'jalon-fiche.pdf');
    expect(vSharer.sharedBytes.single.mime, 'application/pdf');
  });

  String exchangeFile() => jsonEncode({
    'format': 'jalon-echeances',
    'version': 1,
    'source': 'home',
    'items': [
      {'id': 'home:clim', 'family': 'upkeep', 'name': 'Clim test', 'everyMonths': 12},
    ],
  });

  testWidgets('envoyer l\'entretien partage un fichier d\'échange', (pTester) async {
    final vSharer = MemoryFileSharer();
    await open(pTester, MemoryClipboard(), pSharer: vSharer);

    await pTester.tap(find.byKey(const Key('backup-exchange-share')));
    await pTester.pumpAndSettle();

    expect(vSharer.shared.single.name, 'jalon-echeances.json');
    expect(vSharer.shared.single.content, contains('jalon-echeances'));
  });

  testWidgets('lire un échange ajoute l\'entretien une seule fois', (pTester) async {
    final vItems = await open(pTester, MemoryClipboard(), pPick: () async => exchangeFile());

    await pTester.tap(find.byKey(const Key('backup-exchange-import')));
    await pTester.pumpAndSettle();

    expect(find.text('Ajouté : 1 élément'), findsOneWidget);
    expect(vItems.byId('home:clim')?.name, 'Clim test');

    await pTester.tap(find.byKey(const Key('backup-exchange-import')));
    await pTester.pumpAndSettle();

    expect(find.text('Rien de nouveau : tout est déjà dans Jalon.'), findsOneWidget);
    expect(vItems.items, hasLength(2));
  });

  testWidgets('un fichier d\'échange invalide est refusé', (pTester) async {
    final vItems = await open(pTester, MemoryClipboard(), pPick: () async => 'pas un échange');

    await pTester.tap(find.byKey(const Key('backup-exchange-import')));
    await pTester.pumpAndSettle();

    expect(find.text('Ce fichier n\'est pas un échange Jalon valide.'), findsOneWidget);
    expect(vItems.items, hasLength(1));
  });

  testWidgets('le journal des plantages se partage, ou dit qu\'il est vide', (pTester) async {
    final vSharer = MemoryFileSharer();
    final vLog = CrashLog();
    await open(pTester, MemoryClipboard(), pSharer: vSharer, pCrashLog: vLog);

    await pTester.tap(find.byKey(const Key('backup-crash')));
    await pTester.pumpAndSettle();
    expect(find.text('Aucun plantage noté sur ce téléphone.'), findsOneWidget);
    expect(vSharer.shared, isEmpty);

    vLog.record(StateError('x'), StackTrace.fromString('#0 a'), fixedNow);
    await pTester.tap(find.byKey(const Key('backup-crash')));
    await pTester.pumpAndSettle();

    expect(vSharer.shared.single.name, 'jalon-plantages.txt');
    expect(vSharer.shared.single.content, contains('StateError'));
  });

  group('import d\'un agenda', () {
    const vAgenda =
        'BEGIN:VCALENDAR\r\nBEGIN:VEVENT\r\nSUMMARY:Ramonage\r\nDTSTART;VALUE=DATE:20250915\r\n'
        'RRULE:FREQ=YEARLY\r\nEND:VEVENT\r\nBEGIN:VEVENT\r\nSUMMARY:Rendez-vous unique\r\n'
        'DTSTART:20261220T090000Z\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n';

    testWidgets('les événements qui reviennent deviennent des entretiens', (pTester) async {
      final vItems = await open(pTester, MemoryClipboard(), pPick: () async => vAgenda);

      await pTester.tap(find.byKey(const Key('ics-import')));
      await pTester.pumpAndSettle();
      expect(find.text('Ramonage : tous les 12 mois'), findsOneWidget);
      expect(find.textContaining('1 événement laissé de côté'), findsOneWidget);
      await pTester.tap(find.byKey(const Key('ics-import-confirm')));
      await pTester.pumpAndSettle();

      expect(vItems.items.map((pItem) => pItem.name), contains('Ramonage'));
      expect(find.text('1 entretien ajouté'), findsOneWidget);
    });

    testWidgets('sans événement qui revient, rien n\'est proposé', (pTester) async {
      final vItems = await open(
        pTester,
        MemoryClipboard(),
        pPick: () async =>
            'BEGIN:VCALENDAR\r\nBEGIN:VEVENT\r\nSUMMARY:Unique\r\nDTSTART:20261220\r\n'
            'END:VEVENT\r\nEND:VCALENDAR\r\n',
      );

      await pTester.tap(find.byKey(const Key('ics-import')));
      await pTester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.textContaining('Rien à ajouter'), findsOneWidget);
      expect(vItems.items.length, 1);
    });

    testWidgets('renoncer au fichier ou à l\'ajout ne change rien', (pTester) async {
      final vItems = await open(pTester, MemoryClipboard(), pPick: () async => vAgenda);

      await pTester.tap(find.byKey(const Key('ics-import')));
      await pTester.pumpAndSettle();
      await pTester.tap(find.text('Annuler'));
      await pTester.pumpAndSettle();

      expect(vItems.items.length, 1);
    });
  });
}
