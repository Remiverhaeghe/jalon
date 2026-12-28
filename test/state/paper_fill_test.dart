import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/identity_documents.dart';
import 'package:jalon/logic/paper_reader.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/state/paper_fill.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/storage/settings_store.dart';

import '../support/fakes.dart';

const _slipText = '''
BULLETIN DE SALAIRE
Période : Novembre 2026
          Salaire de base           151.67    12.3456    1 872.34
''';

const _idText = '''
Carte nationale d'identité
Date d'expiration 10 10 2033
''';

class _Setup {
  _Setup(this.settings, this.papers, this.folder);

  final SettingsController settings;
  final PapersController papers;
  final PaperFolder folder;

  Paper paper(PaperKind pKind) =>
      Paper(id: 'p', folderId: folder.id, kind: pKind, period: DateTime(2026, 11), proof: 'a.pdf');

  Future<Set<PaperFill>> fill(PaperKind pKind, String pText) => fillFromPaper(
    pSettings: settings,
    pPapers: papers,
    pPaper: paper(pKind),
    pReading: readPaper(pText, papers.folders),
    pFolders: papers.folders,
  );
}

Future<_Setup> _setup({String pOwner = 'marc'}) async {
  final vSettings = SettingsController(MemorySettingsStore());
  await vSettings.load();
  final vPapers = PapersController(MemoryPaperStore(), clock: () => DateTime(2026, 12, 6));
  await vPapers.load();
  final vFolder = await vPapers.addFolder('Marc Fictif', pOwnerId: pOwner);

  return _Setup(vSettings, vPapers, vFolder);
}

void main() {
  test('un bulletin rangé va au contrôle des bulletins du profil du dossier', () async {
    final vSetup = await _setup();

    final vDone = await vSetup.fill(PaperKind.payslip, _slipText);

    expect(vDone, {PaperFill.payslip});
    final vSlip = vSetup.settings.payslips.single;
    expect(vSlip.period, DateTime(2026, 11));
    expect(vSlip.ownerId, 'marc');
    expect(vSlip.baseCents, 187234);
  });

  test('un bulletin déjà là pour le mois est remplacé, pas doublé', () async {
    final vSetup = await _setup();
    await vSetup.fill(PaperKind.payslip, _slipText);
    await vSetup.fill(PaperKind.payslip, _slipText);

    expect(vSetup.settings.payslips, hasLength(1));
  });

  test('un papier d\'une autre sorte ne remplit rien', () async {
    final vSetup = await _setup();

    expect(await vSetup.fill(PaperKind.other, _slipText), isEmpty);
    expect(vSetup.settings.payslips, isEmpty);
  });

  test('une pièce d\'identité lue crée la pièce du dossier avec sa fin de validité', () async {
    final vSetup = await _setup();

    final vDone = await vSetup.fill(PaperKind.identity, _idText);

    expect(vDone, {PaperFill.identity});
    final vList = vSetup.papers.identitiesFor(vSetup.folder.id);
    expect(vList.single.kind, IdentityKind.idCard);
    expect(vList.single.expires, DateTime(2033, 10, 10));
  });

  test('une pièce de la même sorte est mise à jour, pas doublée', () async {
    final vSetup = await _setup();
    await vSetup.fill(PaperKind.identity, _idText);
    await vSetup.fill(PaperKind.identity, _idText.replaceAll('2033', '2036'));

    final vList = vSetup.papers.identitiesFor(vSetup.folder.id);
    expect(vList, hasLength(1));
    expect(vList.single.expires, DateTime(2036, 10, 10));
  });

  test('une pièce sans date lue ne crée rien', () async {
    final vSetup = await _setup();

    expect(await vSetup.fill(PaperKind.identity, 'Carte nationale d\'identité'), isEmpty);
    expect(vSetup.papers.identitiesFor(vSetup.folder.id), isEmpty);
  });

  test('une facture met à jour le montant de l\'abonnement du même fournisseur', () async {
    final vSetup = await _setup();
    final vItems = ItemsController(
      MemoryItemStore([sampleSubscription(pName: 'Engie Exemple')]),
      clock: () => DateTime(2026, 12, 6),
    );
    await vItems.load();
    const vText = '''
Engie Exemple
Facture du 05/11/2026
Net à payer 42,50 €
''';

    final vDone = await fillFromPaper(
      pSettings: vSetup.settings,
      pPapers: vSetup.papers,
      pItems: vItems,
      pPaper: vSetup.paper(PaperKind.energyBill),
      pReading: readPaper(vText, vSetup.papers.folders),
      pFolders: vSetup.papers.folders,
    );

    expect(vDone, {PaperFill.invoice});
    expect(vItems.allItems.single.amountCents, 4250);
  });

  test('annuler retire un bulletin neuf et rend l\'ancien quand il y en avait un', () async {
    final vSetup = await _setup();
    final vUndo = <Future<void> Function()>[];
    await fillFromPaper(
      pSettings: vSetup.settings,
      pPapers: vSetup.papers,
      pPaper: vSetup.paper(PaperKind.payslip),
      pReading: readPaper(_slipText, vSetup.papers.folders),
      pFolders: vSetup.papers.folders,
      pUndo: vUndo,
    );
    expect(vSetup.settings.payslips, hasLength(1));

    await runUndo(vUndo);

    expect(vSetup.settings.payslips, isEmpty);
  });

  test('annuler rend la date de la pièce d\'identité d\'avant', () async {
    final vSetup = await _setup();
    await vSetup.fill(PaperKind.identity, _idText);
    final vUndo = <Future<void> Function()>[];
    await fillFromPaper(
      pSettings: vSetup.settings,
      pPapers: vSetup.papers,
      pPaper: vSetup.paper(PaperKind.identity),
      pReading: readPaper(_idText.replaceAll('2033', '2036'), vSetup.papers.folders),
      pFolders: vSetup.papers.folders,
      pUndo: vUndo,
    );
    expect(vSetup.papers.identitiesFor(vSetup.folder.id).single.expires, DateTime(2036, 10, 10));

    await runUndo(vUndo);

    expect(vSetup.papers.identitiesFor(vSetup.folder.id).single.expires, DateTime(2033, 10, 10));
  });

  test('annuler une pièce neuve la retire', () async {
    final vSetup = await _setup();
    final vUndo = <Future<void> Function()>[];
    await fillFromPaper(
      pSettings: vSetup.settings,
      pPapers: vSetup.papers,
      pPaper: vSetup.paper(PaperKind.identity),
      pReading: readPaper(_idText, vSetup.papers.folders),
      pFolders: vSetup.papers.folders,
      pUndo: vUndo,
    );

    await runUndo(vUndo);

    expect(vSetup.papers.identitiesFor(vSetup.folder.id), isEmpty);
  });
}
