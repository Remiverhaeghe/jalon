import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/pc_bridge.dart';
import 'package:jalon/logic/recovery_crypto.dart';
import 'package:jalon/logic/weekly_send.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/weekly_send_store.dart';
import 'package:jalon/state/my_name_store.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/storage/pc_bridge_store.dart';
import 'package:jalon/ui/papers_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';
import 'backup_pc_test.dart' show MemoryPcLink;

final _now = DateTime(2026, 12, 20, 9);

Future<PapersController> _open(
  WidgetTester pTester,
  MemoryProofStore pProofs,
  List<PaperFolder> pFolders, {
  SettingsController? pSettings,
}) async {
  final vPapers = PapersController(
    MemoryPaperStore(PaperData(folders: pFolders)),
    proofs: pProofs,
    clock: () => _now,
  );
  await vPapers.load();
  pTester.view.physicalSize = const Size(800, 3200);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await initializeDateFormatting('fr');
  await pTester.pumpWidget(localized(PapersScreen(papers: vPapers, settings: pSettings)));
  await pTester.tap(find.byKey(const Key('import-paper')));
  await pTester.pumpAndSettle();
  await pTester.tap(find.byKey(const Key('import-pdfs')));
  await pTester.pumpAndSettle();

  return vPapers;
}

void main() {
  testWidgets('plusieurs PDF sont lus, listés, puis rangés d\'un seul geste', (pTester) async {
    final vProofs = MemoryProofStore()
      ..batch.addAll(['a.pdf', 'b.pdf'])
      ..text = 'Bulletin de salaire, période du 01/11/2026, Paul Fictif';
    final vPapers = await _open(pTester, vProofs, const [
      PaperFolder(id: 'p', name: 'Paul Fictif'),
    ]);

    expect(find.text('Ranger 2 papiers'), findsWidgets);
    expect(find.byKey(const Key('batch-row-0')), findsOneWidget);
    expect(find.byKey(const Key('batch-row-1')), findsOneWidget);

    // Le second bulletin du même mois est décoché d'office : on le recoche pour tout ranger
    await pTester.tap(find.byKey(const Key('batch-row-1')));
    await pTester.pump();
    await pTester.tap(find.byKey(const Key('batch-save')));
    await pTester.pumpAndSettle();

    expect(vPapers.data.papers, hasLength(2));
    expect(vPapers.data.papers.every((pPaper) => pPaper.kind == PaperKind.payslip), isTrue);
    expect(vPapers.data.papers.map((pPaper) => pPaper.proof), containsAll(['a.pdf', 'b.pdf']));
    expect(find.text('2 papiers rangés.'), findsOneWidget);
  });

  testWidgets('une ligne décochée n\'est pas rangée et son fichier est effacé', (pTester) async {
    final vProofs = MemoryProofStore()
      ..batch.addAll(['a.pdf', 'b.pdf'])
      ..text = 'Bulletin de salaire, période du 01/11/2026, Paul Fictif';
    final vPapers = await _open(pTester, vProofs, const [
      PaperFolder(id: 'p', name: 'Paul Fictif'),
    ]);

    // Le second bulletin du même mois est un doublon : il est décoché d'office
    await pTester.tap(find.byKey(const Key('batch-save')));
    await pTester.pumpAndSettle();

    expect(vPapers.data.papers.map((pPaper) => pPaper.proof), ['a.pdf']);
    expect(vProofs.removed, ['b.pdf']);
  });

  testWidgets('sans dossier reconnu, la ligne demande un choix et rien ne se range', (
    pTester,
  ) async {
    final vProofs = MemoryProofStore()
      ..batch.add('a.pdf')
      ..text = 'Bulletin de salaire, période du 01/11/2026';
    final vPapers = await _open(pTester, vProofs, const [
      PaperFolder(id: 'p', name: 'Paul Fictif'),
      PaperFolder(id: 'm', name: 'Marie Exemple'),
    ]);

    expect(find.text('Dossier à choisir'), findsOneWidget);
    expect(pTester.widget<FilledButton>(find.byKey(const Key('batch-save'))).onPressed, isNull);

    await pTester.tap(find.text('Annuler'));
    await pTester.pumpAndSettle();

    expect(vPapers.data.papers, isEmpty);
    expect(vProofs.removed, ['a.pdf']);
  });

  testWidgets('une personne lue sans dossier : la ligne se corrige en créant son dossier', (
    pTester,
  ) async {
    final vProofs = MemoryProofStore()
      ..batch.add('a.pdf')
      ..text = 'Bulletin de salaire, période du 01/11/2026\nMonsieur MARC FICTIF\n1 rue Demo';
    final vPapers = await _open(pTester, vProofs, const [
      PaperFolder(id: 'p', name: 'Autre personne'),
    ]);

    await pTester.tap(find.byKey(const Key('batch-edit-0')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('import-new-folder')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('import-save')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('batch-save')));
    await pTester.pumpAndSettle();

    final vCreated = vPapers.folders.firstWhere((pFolder) => pFolder.name == 'Marc Fictif');
    expect(vPapers.data.papers.single.folderId, vCreated.id);
  });

  testWidgets('les dossiers des personnes lues se créent seuls et leurs papiers y sont rangés', (
    pTester,
  ) async {
    final vProofs = MemoryProofStore()
      ..batch.addAll(['a.pdf', 'b.pdf'])
      ..text = 'Bulletin de salaire, période du 01/11/2026\nMonsieur MARC FICTIF\n1 rue Demo';
    final vPapers = await _open(pTester, vProofs, const [
      PaperFolder(id: 'p', name: 'Autre personne'),
      PaperFolder(id: 'q', name: 'Troisième nom'),
    ]);

    expect(find.byKey(const Key('batch-create-folders')), findsNothing);
    // Le second bulletin du même mois est décoché d'office : on le recoche
    await pTester.tap(find.byKey(const Key('batch-row-1')));
    await pTester.pump();
    await pTester.tap(find.byKey(const Key('batch-save')));
    await pTester.pumpAndSettle();

    final vCreated = vPapers.folders.where((pFolder) => pFolder.name == 'Marc Fictif');
    expect(vCreated, hasLength(1));
    expect(vPapers.data.papers, hasLength(2));
    expect(vPapers.data.papers.every((pPaper) => pPaper.folderId == vCreated.single.id), isTrue);
  });

  testWidgets('les PDF posés sur le PC se récupèrent et se rangent comme un lot', (pTester) async {
    final vProofs = MemoryProofStore()
      ..text = 'Bulletin de salaire, période du 01/11/2026, Paul Fictif';
    final vLink = MemoryPcLink()..box['bulletin.pdf'] = '%PDF-1.4 fictif';
    final vPapers = PapersController(
      MemoryPaperStore(
        const PaperData(
          folders: [PaperFolder(id: 'p', name: 'Paul Fictif')],
        ),
      ),
      proofs: vProofs,
      clock: () => _now,
    );
    await vPapers.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await initializeDateFormatting('fr');
    await pTester.pumpWidget(
      localized(
        PapersScreen(
          papers: vPapers,
          pcBridge: MemoryPcBridgeStore(
            const PcBridge(host: '192.168.1.20', token: 'jeton-fictif'),
          ),
          pcLink: vLink,
        ),
      ),
    );
    await pTester.tap(find.byKey(const Key('import-paper')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('import-pc')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('pcbox-get')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('batch-save')));
    await pTester.pumpAndSettle();

    expect(vPapers.data.papers, hasLength(1));
    expect(vPapers.data.papers.single.kind, PaperKind.payslip);
    // Rangé : le fichier quitte la boîte du PC pour son historique
    expect(vLink.box, isEmpty);
    expect(vLink.history.keys, ['bulletin.pdf']);
  });

  testWidgets('un PC qui refuse l\'historique laisse le papier rangé et le fichier dans la boîte', (
    pTester,
  ) async {
    final vProofs = MemoryProofStore()
      ..text = 'Bulletin de salaire, période du 01/11/2026, Paul Fictif';
    final vLink = MemoryPcLink()
      ..box['bulletin.pdf'] = '%PDF-1.4 fictif'
      ..historyError = 'jeton refusé par le récepteur';
    final vPapers = PapersController(
      MemoryPaperStore(
        const PaperData(
          folders: [PaperFolder(id: 'p', name: 'Paul Fictif')],
        ),
      ),
      proofs: vProofs,
      clock: () => _now,
    );
    await vPapers.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await initializeDateFormatting('fr');
    await pTester.pumpWidget(
      localized(
        PapersScreen(
          papers: vPapers,
          pcBridge: MemoryPcBridgeStore(
            const PcBridge(host: '192.168.1.20', token: 'jeton-fictif'),
          ),
          pcLink: vLink,
        ),
      ),
    );
    await pTester.tap(find.byKey(const Key('import-paper')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('import-pc')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('pcbox-get')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('batch-save')));
    await pTester.pumpAndSettle();

    expect(vPapers.data.papers, hasLength(1));
    expect(vLink.box.keys, ['bulletin.pdf']);
    expect(vLink.history, isEmpty);
  });

  testWidgets('une boîte vide du PC le dit et ne range rien', (pTester) async {
    final vPapers = PapersController(
      MemoryPaperStore(
        const PaperData(
          folders: [PaperFolder(id: 'p', name: 'Paul Fictif')],
        ),
      ),
      proofs: MemoryProofStore(),
      clock: () => _now,
    );
    await vPapers.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await initializeDateFormatting('fr');
    await pTester.pumpWidget(
      localized(
        PapersScreen(
          papers: vPapers,
          pcBridge: MemoryPcBridgeStore(
            const PcBridge(host: '192.168.1.20', token: 'jeton-fictif'),
          ),
          pcLink: MemoryPcLink(),
        ),
      ),
    );
    await pTester.tap(find.byKey(const Key('import-paper')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('import-pc')));
    await pTester.pumpAndSettle();

    expect(find.textContaining('a-envoyer'), findsOneWidget);
    expect(vPapers.data.papers, isEmpty);
  });

  testWidgets('après un import, la sauvegarde chiffrée part sur le PC si l\'envoi est prêt', (
    pTester,
  ) async {
    final vProofs = MemoryProofStore()
      ..text = 'Bulletin de salaire, période du 01/11/2026, Paul Fictif';
    final vLink = MemoryPcLink()..box['bulletin.pdf'] = '%PDF-1.4 fictif';
    final vPapers = PapersController(
      MemoryPaperStore(
        const PaperData(
          folders: [PaperFolder(id: 'p', name: 'Paul Fictif')],
        ),
      ),
      proofs: vProofs,
      clock: () => _now,
    );
    await vPapers.load();
    final vItems = ItemsController(MemoryItemStore([]), clock: () => _now);
    await vItems.load();
    final vKeys = await newRecoveryKeys();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await initializeDateFormatting('fr');
    await pTester.pumpWidget(
      localized(
        PapersScreen(
          papers: vPapers,
          items: vItems,
          pcBridge: MemoryPcBridgeStore(
            const PcBridge(host: '192.168.1.20', token: 'jeton-fictif'),
          ),
          pcLink: vLink,
          weeklySend: MemoryWeeklySendStore(WeeklySend(enabled: true, publicKey: vKeys.publicKey)),
        ),
      ),
    );
    await pTester.tap(find.byKey(const Key('import-paper')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('import-pc')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('pcbox-get')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('batch-save')));
    await pTester.pumpAndSettle();

    expect(vLink.sent.keys.single, startsWith('jalon-sauvegarde-hebdo-'));
  });

  testWidgets('la conseillère lue sur un papier ne crée pas de dossier : il reste chez moi', (
    pTester,
  ) async {
    final vProofs = MemoryProofStore()
      ..batch.add('a.pdf')
      ..text =
          'Bulletin de salaire, période du 01/11/2026\nVotre conseillère\n'
          'Madame LÉA FICTIVE\n1 rue Demo';
    final vPapers = await _open(pTester, vProofs, const [
      PaperFolder(id: 'p', name: 'Autre personne'),
    ]);

    await pTester.tap(find.byKey(const Key('batch-save')));
    await pTester.pumpAndSettle();

    expect(vPapers.folders.map((pFolder) => pFolder.name), ['Autre personne']);
    expect(vPapers.data.papers.single.folderId, 'p');
  });

  testWidgets('« Ce n\'est pas un titulaire » retire le dossier créé d\'office et garde la fiche', (
    pTester,
  ) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setMyName('Alice Exemple');
    final vProofs = MemoryProofStore()
      ..batch.add('a.pdf')
      ..text = 'Bulletin de salaire, période du 01/11/2026\nMonsieur MARC FICTIF\n1 rue Demo';
    final vPapers = await _open(pTester, vProofs, const [
      PaperFolder(id: 'p', name: 'Autre personne'),
      PaperFolder(id: 'q', name: 'Troisième nom'),
    ], pSettings: vSettings);

    expect(vPapers.folders.any((pFolder) => pFolder.name == 'Marc Fictif'), isTrue);
    expect(vSettings.profiles, hasLength(1));

    await pTester.tap(find.byKey(const Key('batch-contact-0')));
    await pTester.pumpAndSettle();

    expect(vSettings.profiles, isEmpty);
    expect(vPapers.folders.map((pFolder) => pFolder.name), ['Autre personne', 'Troisième nom']);
    expect(vSettings.people.single.displayName, 'Marc FICTIF');
    expect(find.byKey(const Key('batch-contact-0')), findsNothing);

    await pTester.tap(find.byKey(const Key('batch-save')));
    await pTester.pumpAndSettle();

    expect(vPapers.data.papers.single.folderId, 'p');
  });
}
