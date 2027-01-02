import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/ui/statements_screen.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jalon/l10n/gen/app_localizations_fr.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/file_sharer.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/folder_screen.dart';
import 'package:jalon/ui/paper_text.dart';
import 'package:jalon/ui/papers_screen.dart';
import 'package:jalon/ui/pdf_viewer_screen.dart';
import 'package:jalon/ui/proof_viewer.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

Future<PapersController> open(
  WidgetTester pTester, [
  PaperData pData = const PaperData(),
  TextFilePicker pPickFile = pickTextFile,
]) async {
  final vPapers = PapersController(MemoryPaperStore(pData), clock: () => fixedNow);
  await vPapers.load();
  pTester.view.physicalSize = const Size(800, 3200);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await pTester.pumpWidget(localized(PapersScreen(papers: vPapers, pickFile: pPickFile)));

  return vPapers;
}

PaperData sample() => PaperData(
  folders: const [PaperFolder(id: 'f', name: 'Dossier test')],
  rules: [PaperRule(id: 'r', folderId: 'f', kind: PaperKind.payslip, from: DateTime(2026, 9))],
  papers: [Paper(id: 'p', folderId: 'f', kind: PaperKind.payslip, period: DateTime(2026, 9))],
  todos: const [PaperTodo(id: 't', folderId: 'f', kind: TodoKind.pay, title: 'Facture test')],
);

Future<void> openFolderWithPhoto(WidgetTester pTester, MemoryProofStore pProofs) async {
  final vPapers = PapersController(
    MemoryPaperStore(
      PaperData(
        folders: const [PaperFolder(id: 'f', name: 'Dossier test')],
        papers: [
          Paper(
            id: 'p',
            folderId: 'f',
            kind: PaperKind.energyBill,
            period: DateTime(2026, 9),
            proof: 'photo.jpg',
          ),
        ],
      ),
    ),
    proofs: pProofs,
    clock: () => fixedNow,
  );
  await vPapers.load();
  pTester.view.physicalSize = const Size(800, 3200);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await pTester.pumpWidget(localized(FolderScreen(papers: vPapers, folderId: 'f')));
}

final _onePixelPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  testWidgets('lire un papier photographié montre le jour, le montant et l\'émetteur', (
    pTester,
  ) async {
    final vProofs = MemoryProofStore()
      ..text = 'Fournisseur Demo\nFacture du 12/09/2026\nTotal TTC 84,20 €'
      ..names.add('photo.jpg');
    await openFolderWithPhoto(pTester, vProofs);

    await pTester.tap(find.byKey(const Key('paper-read-p')));
    await pTester.pumpAndSettle();

    expect(find.textContaining('84,20'), findsOneWidget);
    expect(find.textContaining('12 sept. 2026'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('paper-read-close')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('paper-read-close')), findsNothing);
  });

  testWidgets('un papier illisible le dit sans rien afficher d\'autre', (pTester) async {
    await openFolderWithPhoto(pTester, MemoryProofStore());

    await pTester.tap(find.byKey(const Key('paper-read-p')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('paper-read-close')), findsNothing);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('sans dossier, l\'écran invite à en créer un', (pTester) async {
    await open(pTester);

    expect(find.textContaining('Aucun dossier'), findsOneWidget);
  });

  testWidgets('créer un dossier le fait apparaître', (pTester) async {
    final vPapers = await open(pTester);

    await pTester.tap(find.byKey(const Key('new-folder')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('folder-name')), 'Dossier test');
    await pTester.tap(find.byKey(const Key('folder-save')));
    await pTester.pumpAndSettle();

    expect(vPapers.folders.single.name, 'Dossier test');
    expect(find.text('Dossier test'), findsOneWidget);
    final vId = vPapers.folders.single.id;
    expect(
      find.descendant(of: find.byKey(Key('folder-missing-$vId')), matching: find.text('0/0')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byKey(Key('folder-todos-$vId')), matching: find.text('0/0')),
      findsOneWidget,
    );
  });

  testWidgets(
    'un dossier annonce les papiers là sur les papiers attendus et les démarches faites sur le total',
    (pTester) async {
      await open(pTester, sample());

      expect(
        find.descendant(of: find.byKey(const Key('folder-missing-f')), matching: find.text('1/3')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: find.byKey(const Key('folder-todos-f')), matching: find.text('0/1')),
        findsOneWidget,
      );
    },
  );

  testWidgets('la fiche liste les manques par type et « Je l\'ai » en retire un', (pTester) async {
    final vPapers = await open(pTester, sample());
    await pTester.tap(find.text('Dossier test'));
    await pTester.pumpAndSettle();

    expect(find.text('Fiche de paie : 2 manquants'), findsOneWidget);
    expect(find.text('octobre 2026'), findsOneWidget);
    expect(find.text('Facture test'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('have-payslip-2026-10')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('have-nophoto')));
    await pTester.pumpAndSettle();

    expect(vPapers.missingFor('f'), hasLength(1));
    expect(find.text('Fiche de paie : 1 manquant'), findsOneWidget);
  });

  testWidgets('cocher une chose à faire la retire de la liste', (pTester) async {
    await open(pTester, sample());
    await pTester.tap(find.text('Dossier test'));
    await pTester.pumpAndSettle();

    await pTester.tap(find.byKey(const Key('todo-t')));
    await pTester.pumpAndSettle();

    expect(find.text('Facture test'), findsNothing);
    expect(find.text('Rien à faire pour l\'instant'), findsOneWidget);
  });

  testWidgets('ajouter une chose à faire l\'affiche', (pTester) async {
    final vPapers = await open(pTester, sample());
    await pTester.tap(find.text('Dossier test'));
    await pTester.pumpAndSettle();

    await pTester.tap(find.byKey(const Key('add-todo')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('todo-title')), 'Chaudière test');
    await pTester.tap(find.byKey(const Key('todo-save')));
    await pTester.pumpAndSettle();

    expect(vPapers.todosFor('f'), hasLength(2));
    expect(find.text('Chaudière test'), findsOneWidget);
  });

  testWidgets('ajouter un papier attendu crée des manques', (pTester) async {
    final vPapers = await open(
      pTester,
      const PaperData(
        folders: [PaperFolder(id: 'f', name: 'Dossier test')],
      ),
    );
    await pTester.tap(find.text('Dossier test'));
    await pTester.pumpAndSettle();

    await pTester.tap(find.byKey(const Key('add-rule')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('rule-save')));
    await pTester.pumpAndSettle();

    expect(vPapers.rulesFor('f').single.kind, PaperKind.payslip);
    expect(vPapers.missingFor('f'), isNotEmpty);
  });

  testWidgets('supprimer le dossier le retire et revient à la liste', (pTester) async {
    final vPapers = await open(pTester, sample());
    await pTester.tap(find.text('Dossier test'));
    await pTester.pumpAndSettle();

    await pTester.tap(find.byKey(const Key('folder-delete')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('folder-delete-ok')));
    await pTester.pumpAndSettle();

    expect(vPapers.folders, isEmpty);
    expect(find.textContaining('Aucun dossier'), findsOneWidget);
  });

  testWidgets('une démarche se marque envoyée puis en attente de retour', (pTester) async {
    final vPapers = await open(pTester, sample());

    await pTester.tap(find.byKey(const Key('folder-f')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('todo-stage-t')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('todo-stage-sent')));
    await pTester.pumpAndSettle();

    expect(vPapers.todosFor('f').single.stage, TodoStage.sent);
    expect(vPapers.todosFor('f').single.sentOn, DateTime(2026, 12, 6));
    expect(find.textContaining('Envoyé, aujourd'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('todo-stage-t')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('todo-stage-waiting')));
    await pTester.pumpAndSettle();

    expect(vPapers.todosFor('f').single.stage, TodoStage.waiting);
    expect(vPapers.todosFor('f').single.sentOn, DateTime(2026, 12, 6));
    expect(find.textContaining('En attente de retour'), findsWidgets);
  });

  testWidgets('une démarche envoyée propose une relance préremplie', (pTester) async {
    await open(pTester, sample());
    await pTester.tap(find.byKey(const Key('folder-f')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('todo-followup-t')), findsNothing);

    await pTester.tap(find.byKey(const Key('todo-stage-t')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('todo-stage-sent')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('todo-followup-t')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('letter-body')), findsOneWidget);
    expect(find.textContaining('Je me permets de revenir vers vous'), findsOneWidget);
  });

  testWidgets('le journal d\'une démarche garde les lignes ajoutées', (pTester) async {
    final vPapers = await open(pTester, sample());
    await pTester.tap(find.byKey(const Key('folder-f')));
    await pTester.pumpAndSettle();

    await pTester.tap(find.byKey(const Key('todo-journal-t')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('journal-text')), 'Appel : dossier bien reçu');
    await pTester.tap(find.byKey(const Key('journal-add')));
    await pTester.pumpAndSettle();

    expect(vPapers.data.todos.single.notes.single.text, 'Appel : dossier bien reçu');
    expect(find.text('Appel : dossier bien reçu'), findsOneWidget);
  });

  testWidgets('une démarche type crée un dossier et ses étapes', (pTester) async {
    final vPapers = await open(pTester);

    await pTester.tap(find.byKey(const Key('open-person-actions')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('person-action-procedure')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('procedure-moving')));
    await pTester.pumpAndSettle();

    expect(vPapers.data.folders.single.name, 'Déménagement');
    expect(vPapers.data.todos.length, 5);
    expect(
      vPapers.data.todos.every((pTodo) => pTodo.folderId == vPapers.data.folders.single.id),
      isTrue,
    );
  });

  testWidgets('exporter un dossier le partage en PDF', (pTester) async {
    final vPapers = PapersController(MemoryPaperStore(sample()), clock: () => fixedNow);
    await vPapers.load();
    final vSharer = MemoryFileSharer();
    await pTester.pumpWidget(
      localized(FolderScreen(papers: vPapers, folderId: 'f', sharer: vSharer)),
    );

    await pTester.runAsync(() async {
      await pTester.tap(find.byKey(const Key('folder-export')));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });

    expect(vSharer.sharedBytes.single.name, 'dossier-f.pdf');
    expect(vSharer.sharedBytes.single.mime, 'application/pdf');
  });

  test('le résumé d\'un dossier liste ce qui manque, ce qu\'on a et les démarches', () {
    final vData = PaperData(
      folders: const [PaperFolder(id: 'f', name: 'Dossier test')],
      rules: [PaperRule(id: 'r', folderId: 'f', kind: PaperKind.payslip, from: DateTime(2026, 9))],
      papers: [Paper(id: 'p', folderId: 'f', kind: PaperKind.payslip, period: DateTime(2026, 9))],
      todos: [
        PaperTodo(
          id: 't',
          folderId: 'f',
          kind: TodoKind.ask,
          title: 'Demande test',
          stage: TodoStage.sent,
          sentOn: DateTime(2026, 11, 20),
          notes: [TodoNote(on: DateTime(2026, 11, 25), text: 'Relancé')],
        ),
      ],
    );

    final vLines = folderSummaryLines(AppLocalizationsFr(), 'fr', vData, 'f', fixedNow);

    expect(vLines.first, 'Établi le 06/12/2026');
    expect(vLines.any((pLine) => pLine.contains('Demande test : Envoyé')), isTrue);
    expect(vLines.any((pLine) => pLine.contains('25/11/2026 : Relancé')), isTrue);
    expect(vLines.where((pLine) => pLine.startsWith('# ')).length, 3);
  });

  group('point du Classeur', () {
    const vExchange =
        '{"format": "jalon-papiers", "version": 1, "documents": ['
        '{"personne": "dossier-test", "type": "payslip", "periode": "2026-09"},'
        '{"personne": "dossier-test", "type": "payslip", "periode": "2026-10"},'
        '{"personne": "inconnu", "type": "payslip", "periode": "2026-10"}],'
        '"manquants": [{"personne": "dossier-test", "type": "payslip", "periode": "2026-11"}]}';

    testWidgets('les papiers rangés sur le PC deviennent des papiers en main', (pTester) async {
      final vPapers = await open(pTester, sample(), () async => vExchange);

      await pTester.tap(find.byKey(const Key('import-classeur')));
      await pTester.pumpAndSettle();

      expect(find.text('1 papier rangé sur le PC à noter'), findsOneWidget);
      expect(find.text('1 déjà noté'), findsOneWidget);
      expect(find.text('Sans dossier du même nom : inconnu'), findsOneWidget);
      expect(find.text('1 papier manquant selon le Classeur'), findsOneWidget);

      await pTester.tap(find.byKey(const Key('classeur-confirm')));
      await pTester.pumpAndSettle();

      expect(vPapers.papersFor('f').length, 2);
      expect(find.text('1 élément repris'), findsOneWidget);
    });

    testWidgets('un fichier qui n\'est pas un point du Classeur est refusé', (pTester) async {
      final vPapers = await open(pTester, sample(), () async => '{"format": "autre"}');

      await pTester.tap(find.byKey(const Key('import-classeur')));
      await pTester.pumpAndSettle();

      expect(find.textContaining("n'est pas un point du Classeur"), findsOneWidget);
      expect(vPapers.papersFor('f').length, 1);
    });

    testWidgets('renoncer au choix du fichier ne change rien', (pTester) async {
      final vPapers = await open(pTester, sample(), () async => null);

      await pTester.tap(find.byKey(const Key('import-classeur')));
      await pTester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(vPapers.papersFor('f').length, 1);
    });

    testWidgets('sans rien de neuf, on peut seulement fermer', (pTester) async {
      await open(pTester, sample(), () async => '{"format": "jalon-papiers", "version": 1}');

      await pTester.tap(find.byKey(const Key('import-classeur')));
      await pTester.pumpAndSettle();

      expect(find.text('Rien à importer : aucun document rangé.'), findsOneWidget);
      expect(find.byKey(const Key('classeur-confirm')), findsNothing);
      await pTester.tap(find.text('Annuler'));
      await pTester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    });
  });

  testWidgets('une personne lue sur le papier sans dossier : on propose de le créer', (
    pTester,
  ) async {
    final vProofs = MemoryProofStore(next: 'doc.pdf')
      ..text = 'Bulletin de salaire, période du 01/11/2026\nMonsieur MARC FICTIF\n1 rue Demo';
    final vPapers = PapersController(
      MemoryPaperStore(
        const PaperData(
          folders: [PaperFolder(id: 'p', name: 'Autre personne')],
        ),
      ),
      proofs: vProofs,
      clock: () => fixedNow,
    );
    await vPapers.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await initializeDateFormatting('fr');
    await pTester.pumpWidget(localized(PapersScreen(papers: vPapers)));

    await pTester.tap(find.byKey(const Key('import-paper')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('import-pdf')));
    await pTester.pumpAndSettle();

    expect(find.text('Créer le dossier « Marc Fictif »'), findsOneWidget);
    await pTester.tap(find.byKey(const Key('import-new-folder')));
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('import-new-folder')), findsNothing);
    await pTester.tap(find.byKey(const Key('import-save')));
    await pTester.pumpAndSettle();

    final vCreated = vPapers.folders.firstWhere((pFolder) => pFolder.name == 'Marc Fictif');
    expect(vPapers.data.papers.single.folderId, vCreated.id);
  });

  testWidgets("l'adresse lue sur le papier remplit la fiche contact de la personne", (
    pTester,
  ) async {
    final vProofs = MemoryProofStore(next: 'doc.pdf')
      ..text =
          'Bulletin de salaire, période du 01/11/2026\nMonsieur MARC FICTIF\n12 rue des Lilas\n69000 LYON';
    final vPapers = PapersController(
      MemoryPaperStore(
        const PaperData(
          folders: [PaperFolder(id: 'p', name: 'Autre personne')],
        ),
      ),
      proofs: vProofs,
      clock: () => fixedNow,
    );
    await vPapers.load();
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await initializeDateFormatting('fr');
    await pTester.pumpWidget(localized(PapersScreen(papers: vPapers, settings: vSettings)));

    await pTester.tap(find.byKey(const Key('import-paper')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('import-pdf')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('import-fill-contact')));
    await pTester.pumpAndSettle();

    final vPerson = vSettings.people.single;
    expect(vPerson.firstName, 'Marc');
    expect(vPerson.lastName, 'Fictif');
    expect(vPerson.address, '12 rue des Lilas, 69000 Lyon');
  });

  testWidgets('un document importé est lu, rangé dans le dossier de la personne', (pTester) async {
    final vProofs = MemoryProofStore(next: 'doc.pdf')
      ..text = 'Bulletin de salaire, période du 01/11/2026, Paul Fictif';
    final vPapers = PapersController(
      MemoryPaperStore(
        const PaperData(
          folders: [PaperFolder(id: 'p', name: 'Paul Fictif')],
        ),
      ),
      proofs: vProofs,
      clock: () => fixedNow,
    );
    await vPapers.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await initializeDateFormatting('fr');
    await pTester.pumpWidget(localized(PapersScreen(papers: vPapers)));

    await pTester.tap(find.byKey(const Key('import-paper')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('import-pdf')));
    await pTester.pumpAndSettle();

    expect(find.text('Lu dans le document : vérifie puis range.'), findsOneWidget);
    expect(find.text('novembre 2026'), findsOneWidget);
    await pTester.tap(find.byKey(const Key('import-save')));
    await pTester.pumpAndSettle();

    final vPaper = vPapers.data.papers.single;
    expect(vPaper.folderId, 'p');
    expect(vPaper.kind, PaperKind.payslip);
    expect(vPaper.period, DateTime(2026, 11));
    expect(vPaper.proof, 'doc.pdf');
    expect(find.text('Rangé dans Paul Fictif'), findsOneWidget);
    expect(find.byKey(const Key('import-another')), findsOneWidget);
  });

  testWidgets('renoncer à l\'import efface le document rangé', (pTester) async {
    final vProofs = MemoryProofStore(next: 'doc.pdf');
    final vPapers = PapersController(
      MemoryPaperStore(
        const PaperData(
          folders: [PaperFolder(id: 'p', name: 'Paul')],
        ),
      ),
      proofs: vProofs,
      clock: () => fixedNow,
    );
    await vPapers.load();
    await pTester.pumpWidget(localized(PapersScreen(papers: vPapers)));

    await pTester.tap(find.byKey(const Key('import-paper')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('import-pdf')));
    await pTester.pumpAndSettle();
    expect(find.textContaining('Pas de texte lisible'), findsOneWidget);
    await pTester.tap(find.text('Annuler'));
    await pTester.pumpAndSettle();

    expect(vProofs.removed, ['doc.pdf']);
    expect(vPapers.data.papers, isEmpty);
  });

  testWidgets('un relevé de compte en PDF s\'ouvre dans l\'analyse des relevés', (pTester) async {
    final vProofs = MemoryProofStore(next: 'releve.pdf')..names.add('releve.pdf');
    final vPapers = PapersController(
      MemoryPaperStore(
        PaperData(
          folders: const [PaperFolder(id: 'f', name: 'Dossier test')],
          papers: [
            Paper(
              id: 'p',
              folderId: 'f',
              kind: PaperKind.bankStatement,
              period: DateTime(2026, 9),
              proof: 'releve.pdf',
            ),
          ],
        ),
      ),
      proofs: vProofs,
      clock: () => fixedNow,
    );
    await vPapers.load();
    final vItems = ItemsController(MemoryItemStore(), clock: () => fixedNow);
    await vItems.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(
      localized(FolderScreen(papers: vPapers, folderId: 'f', items: vItems)),
    );
    await pTester.pumpAndSettle();

    await pTester.tap(find.byKey(const Key('paper-read-p')));
    await pTester.pumpAndSettle();

    expect(find.byType(StatementsScreen), findsOneWidget);
  });

  group('papiers en main', () {
    testWidgets('supprimer un papier efface sa ligne et son fichier', (pTester) async {
      final vProofs = MemoryProofStore()..names.add('photo.jpg');
      await openFolderWithPhoto(pTester, vProofs);

      await pTester.tap(find.byKey(const Key('paper-delete-p')));
      await pTester.pumpAndSettle();
      await pTester.tap(find.byKey(const Key('paper-delete-ok')));
      await pTester.pumpAndSettle();

      expect(find.byKey(const Key('paper-p')), findsNothing);
      expect(vProofs.removed, ['photo.jpg']);
    });

    testWidgets('renoncer à supprimer garde le papier', (pTester) async {
      await openFolderWithPhoto(pTester, MemoryProofStore()..names.add('photo.jpg'));

      await pTester.tap(find.byKey(const Key('paper-delete-p')));
      await pTester.pumpAndSettle();
      await pTester.tap(find.text('Annuler'));
      await pTester.pumpAndSettle();

      expect(find.byKey(const Key('paper-p')), findsOneWidget);
    });

    testWidgets('un papier sans fichier se supprime mais ne se lit pas', (pTester) async {
      final vPapers = PapersController(
        MemoryPaperStore(
          PaperData(
            folders: const [PaperFolder(id: 'f', name: 'Dossier test')],
            papers: [
              Paper(id: 'q', folderId: 'f', kind: PaperKind.payslip, period: DateTime(2026, 9)),
            ],
          ),
        ),
        proofs: MemoryProofStore(),
        clock: () => fixedNow,
      );
      await vPapers.load();
      pTester.view.physicalSize = const Size(800, 3200);
      pTester.view.devicePixelRatio = 1;
      addTearDown(pTester.view.reset);
      await pTester.pumpWidget(localized(FolderScreen(papers: vPapers, folderId: 'f')));

      expect(find.text('Sans fichier'), findsOneWidget);
      expect(find.byKey(const Key('paper-read-q')), findsNothing);
      expect(find.byKey(const Key('paper-open-q')), findsNothing);
      await pTester.tap(find.byKey(const Key('paper-delete-q')));
      await pTester.pumpAndSettle();
      await pTester.tap(find.byKey(const Key('paper-delete-ok')));
      await pTester.pumpAndSettle();

      expect(vPapers.data.papers, isEmpty);
    });

    testWidgets('voir une photo l\'ouvre en grand', (pTester) async {
      await openFolderWithPhoto(pTester, MemoryProofStore()..names.add('photo.jpg'));

      await pTester.tap(find.byKey(const Key('paper-open-p')));
      await pTester.pumpAndSettle();

      expect(find.byType(ProofViewer), findsOneWidget);
    });

    testWidgets('une photo absente le dit', (pTester) async {
      final vProofs = MemoryProofStore()..names.add('photo.jpg');
      await openFolderWithPhoto(pTester, vProofs);
      vProofs.names.clear();

      await pTester.tap(find.byKey(const Key('paper-open-p')));
      await pTester.pumpAndSettle();

      expect(find.byType(ProofViewer), findsNothing);
      expect(find.byType(SnackBar), findsOneWidget);
    });

    testWidgets('voir un PDF l\'affiche page par page, avec un bouton d\'envoi', (pTester) async {
      final vProofs = MemoryProofStore()..names.add('doc.pdf');
      final vSharer = _Sharer();
      final vPapers = PapersController(
        MemoryPaperStore(
          PaperData(
            folders: const [PaperFolder(id: 'f', name: 'Dossier test')],
            papers: [
              Paper(
                id: 'd',
                folderId: 'f',
                kind: PaperKind.payslip,
                period: DateTime(2026, 9),
                proof: 'doc.pdf',
              ),
            ],
          ),
        ),
        proofs: vProofs,
        clock: () => fixedNow,
      );
      await vPapers.load();
      pTester.view.physicalSize = const Size(800, 3200);
      pTester.view.devicePixelRatio = 1;
      addTearDown(pTester.view.reset);
      await pTester.pumpWidget(
        localized(
          FolderScreen(
            papers: vPapers,
            folderId: 'f',
            sharer: vSharer,
            rasterizer: (pPdf, {int pMaxPages = 4}) async => [_onePixelPng],
          ),
        ),
      );

      await pTester.tap(find.byKey(const Key('paper-open-d')));
      await pTester.pumpAndSettle();
      expect(find.byType(PdfViewerScreen), findsOneWidget);
      expect(find.byKey(const Key('pdf-page-0')), findsOneWidget);
      expect(vSharer.names, isEmpty);

      await pTester.tap(find.byKey(const Key('pdf-share')));
      await pTester.pumpAndSettle();
      expect(vSharer.names, ['doc.pdf']);
      Navigator.of(pTester.element(find.byType(PdfViewerScreen))).pop();
      await pTester.pumpAndSettle();

      vProofs.text = 'Bulletin de salaire\nPériode du 01/09/2026\nDossier test';
      await pTester.tap(find.byKey(const Key('paper-read-d')));
      await pTester.pumpAndSettle();
      expect(find.byKey(const Key('paper-read-close')), findsOneWidget);
      expect(find.textContaining('Sorte'), findsOneWidget);
      expect(find.byKey(const Key('paper-read-differs')), findsNothing);
    });

    testWidgets('un PDF qui ne se dessine pas se propose à l\'envoi', (pTester) async {
      pTester.view.physicalSize = const Size(800, 3200);
      pTester.view.devicePixelRatio = 1;
      addTearDown(pTester.view.reset);
      final vProofs = MemoryProofStore()..names.add('doc.pdf');
      final vPapers = PapersController(
        MemoryPaperStore(
          PaperData(
            folders: const [PaperFolder(id: 'f', name: 'Dossier test')],
            papers: [
              Paper(
                id: 'd',
                folderId: 'f',
                kind: PaperKind.payslip,
                period: DateTime(2026, 9),
                proof: 'doc.pdf',
              ),
            ],
          ),
        ),
        proofs: vProofs,
        clock: () => fixedNow,
      );
      await vPapers.load();
      await pTester.pumpWidget(
        localized(
          FolderScreen(
            papers: vPapers,
            folderId: 'f',
            rasterizer: (pPdf, {int pMaxPages = 4}) async => throw StateError('illisible'),
          ),
        ),
      );
      await pTester.tap(find.byKey(const Key('paper-open-d')));
      await pTester.pumpAndSettle();

      expect(find.byKey(const Key('pdf-unreadable')), findsOneWidget);
      expect(find.byKey(const Key('pdf-share')), findsOneWidget);
    });

    testWidgets('une sorte lue différente de la sorte rangée est signalée', (pTester) async {
      final vProofs = MemoryProofStore()
        ..text = 'Quittance de loyer, mars 2026'
        ..names.add('photo.jpg');
      await openFolderWithPhoto(pTester, vProofs);

      await pTester.tap(find.byKey(const Key('paper-read-p')));
      await pTester.pumpAndSettle();

      expect(find.byKey(const Key('paper-read-differs')), findsOneWidget);
    });

    testWidgets('un papier identique à l\'import demande quoi faire', (pTester) async {
      final vProofs = MemoryProofStore(next: 'doc.pdf')
        ..text = 'Bulletin de salaire, période du 01/11/2026, Paul Fictif';
      final vPapers = PapersController(
        MemoryPaperStore(
          PaperData(
            folders: const [PaperFolder(id: 'p', name: 'Paul Fictif')],
            papers: [
              Paper(
                id: 'old',
                folderId: 'p',
                kind: PaperKind.payslip,
                period: DateTime(2026, 11),
                proof: 'ancien.pdf',
              ),
            ],
          ),
        ),
        proofs: vProofs,
        clock: () => fixedNow,
      );
      await vPapers.load();
      pTester.view.physicalSize = const Size(800, 3200);
      pTester.view.devicePixelRatio = 1;
      addTearDown(pTester.view.reset);
      await pTester.pumpWidget(localized(PapersScreen(papers: vPapers)));

      Future<void> importOnce() async {
        await pTester.tap(find.byKey(const Key('import-paper')));
        await pTester.pumpAndSettle();
        await pTester.tap(find.byKey(const Key('import-pdf')));
        await pTester.pumpAndSettle();
        await pTester.tap(find.byKey(const Key('import-save')));
        await pTester.pumpAndSettle();
      }

      await importOnce();
      await pTester.tap(find.byKey(const Key('dup-cancel')));
      await pTester.pumpAndSettle();
      expect(vPapers.data.papers.length, 1);
      expect(vProofs.removed, ['doc.pdf']);

      await importOnce();
      await pTester.tap(find.byKey(const Key('dup-keep')));
      await pTester.pumpAndSettle();
      expect(vPapers.data.papers.length, 2);

      await importOnce();
      await pTester.tap(find.byKey(const Key('dup-replace')));
      await pTester.pumpAndSettle();
      expect(vPapers.papersFor('p').single.proof, 'doc.pdf');
      expect(vPapers.archivedFor('p').length, 2);
      expect(vPapers.data.papers.length, 3);
    });
  });

  testWidgets('chaque papier dit jusqu\'à quand le garder, ou qu\'on peut le jeter', (
    pTester,
  ) async {
    final vPapers = PapersController(
      MemoryPaperStore(
        PaperData(
          folders: const [PaperFolder(id: 'f', name: 'Dossier test')],
          papers: [
            Paper(id: 'vieux', folderId: 'f', kind: PaperKind.phoneBill, period: DateTime(2024)),
            Paper(
              id: 'loyer',
              folderId: 'f',
              kind: PaperKind.rentReceipt,
              period: DateTime(2026, 6),
            ),
            Paper(id: 'paie', folderId: 'f', kind: PaperKind.payslip, period: DateTime(2020)),
          ],
        ),
      ),
      clock: () => fixedNow,
    );
    await vPapers.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(FolderScreen(papers: vPapers, folderId: 'f')));
    await pTester.pump();

    expect(
      find.descendant(
        of: find.byKey(const Key('paper-vieux')),
        matching: find.text('Délai de conservation passé : à jeter ou à archiver'),
      ),
      findsOneWidget,
    );
    expect(find.text('À garder jusqu\'en 2029'), findsOneWidget);
    expect(find.byKey(const Key('paper-keep-paie')), findsNothing);
  });

  testWidgets('les papiers au délai passé se retirent d\'un coup, sur confirmation', (
    pTester,
  ) async {
    final vPapers = await open(
      pTester,
      PaperData(
        folders: const [PaperFolder(id: 'f', name: 'Dossier test')],
        papers: [
          Paper(id: 'a', folderId: 'f', kind: PaperKind.phoneBill, period: DateTime(2023)),
          Paper(id: 'b', folderId: 'f', kind: PaperKind.phoneBill, period: DateTime(2024)),
          Paper(id: 'c', folderId: 'f', kind: PaperKind.payslip, period: DateTime(2020)),
        ],
      ),
    );
    await pTester.pump();

    expect(find.text('2 papiers à jeter ou à archiver'), findsOneWidget);
    await pTester.tap(find.byKey(const Key('retention-open')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('retention-close')));
    await pTester.pumpAndSettle();
    expect(vPapers.data.papers, hasLength(3));

    await pTester.tap(find.byKey(const Key('retention-open')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('retention-remove')));
    await pTester.pumpAndSettle();

    expect(vPapers.data.papers.map((v) => v.id), ['c']);
    expect(find.byKey(const Key('retention-open')), findsNothing);
  });
}

class _Sharer implements FileSharer {
  final names = <String>[];

  @override
  Future<void> shareBytes(String pName, Uint8List pBytes, {required String pMime}) async {
    names.add(pName);
  }

  @override
  Future<void> shareText(String pName, String pContent, {required String pMime}) async {}
}
