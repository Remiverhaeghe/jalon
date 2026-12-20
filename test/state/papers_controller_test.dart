import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/identity_documents.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/statement_bank.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/storage/proof_store.dart';

import '../support/fakes.dart';

void main() {
  late MemoryPaperStore store;
  late MemoryProofStore proofs;
  late PapersController controller;

  setUp(() {
    store = MemoryPaperStore();
    proofs = MemoryProofStore();
    controller = PapersController(store, proofs: proofs, clock: () => fixedNow);
  });

  test('un dossier créé est rangé et retrouvable', () async {
    final vFolder = await controller.addFolder('  Dossier test  ');

    expect(vFolder.name, 'Dossier test');
    expect(controller.folderById(vFolder.id)?.name, 'Dossier test');
    expect(controller.folderById('inconnu'), isNull);
    expect(store.saved.folders, hasLength(1));
  });

  test('deux identifiants demandés au même instant restent différents', () async {
    final vA = await controller.addFolder('A');
    final vB = await controller.addFolder('B');

    expect(vA.id, isNot(vB.id));
  });

  test('un papier attendu fait apparaître les manques, un papier en main les retire', () async {
    final vFolder = await controller.addFolder('Dossier test');
    await controller.addRule(vFolder.id, PaperKind.payslip, DateTime(2026, 9, 12));

    expect(controller.missingFor(vFolder.id).map((pItem) => pItem.period), [
      DateTime(2026, 9),
      DateTime(2026, 10),
      DateTime(2026, 11),
    ]);

    final vPhoto = await controller.addPaper(vFolder.id, PaperKind.payslip, DateTime(2026, 10, 20));

    expect(vPhoto, isTrue);
    expect(controller.missingFor(vFolder.id), hasLength(2));
    expect(controller.papersFor(vFolder.id).single.period, DateTime(2026, 10));
  });

  test(
    'un papier noté avec une photo garde le nom du fichier, sans photo il n\'en a pas',
    () async {
      final vFolder = await controller.addFolder('Dossier test');
      await controller.addPaper(
        vFolder.id,
        PaperKind.taxNotice,
        DateTime(2025, 7),
        pSource: ProofSource.camera,
      );
      await controller.addPaper(vFolder.id, PaperKind.taxNotice, DateTime(2024, 7));

      final vPapers = controller.papersFor(vFolder.id);

      expect(vPapers.first.proof, 'photo.jpg');
      expect(vPapers.first.period, DateTime(2025));
      expect(vPapers.last.proof, isNull);
      expect(proofs.sources, [ProofSource.camera]);
    },
  );

  test('renoncer à la photo note quand même le papier et le dit', () async {
    final vFolder = await controller.addFolder('Dossier test');
    proofs.next = null;

    final vPhoto = await controller.addPaper(
      vFolder.id,
      PaperKind.payslip,
      DateTime(2026, 11),
      pSource: ProofSource.gallery,
    );

    expect(vPhoto, isFalse);
    expect(controller.papersFor(vFolder.id).single.proof, isNull);
  });

  test('retirer un papier efface sa photo', () async {
    final vFolder = await controller.addFolder('Dossier test');
    await controller.addPaper(
      vFolder.id,
      PaperKind.payslip,
      DateTime(2026, 11),
      pSource: ProofSource.camera,
    );

    await controller.removePaper(controller.papersFor(vFolder.id).single.id);

    expect(controller.papersFor(vFolder.id), isEmpty);
    expect(proofs.removed, ['photo.jpg']);
  });

  test('ranger un papier parmi les anciennes versions le garde, avec sa photo', () async {
    final vFolder = await controller.addFolder('Dossier test');
    await controller.addPaper(
      vFolder.id,
      PaperKind.payslip,
      DateTime(2026, 11),
      pSource: ProofSource.camera,
    );
    final vId = controller.papersFor(vFolder.id).single.id;

    await controller.setPaperArchived(vId, pArchived: true);

    expect(controller.papersFor(vFolder.id), isEmpty);
    expect(controller.archivedFor(vFolder.id).single.id, vId);
    expect(proofs.removed, isEmpty);

    await controller.setPaperArchived(vId, pArchived: false);

    expect(controller.papersFor(vFolder.id).single.id, vId);
    expect(controller.archivedFor(vFolder.id), isEmpty);
  });

  test('supprimer un dossier retire ses règles, ses papiers, ses à-faire et ses photos', () async {
    final vA = await controller.addFolder('A');
    final vB = await controller.addFolder('B');
    await controller.addRule(vA.id, PaperKind.payslip, DateTime(2026, 9));
    await controller.addPaper(
      vA.id,
      PaperKind.payslip,
      DateTime(2026, 9),
      pSource: ProofSource.camera,
    );
    await controller.addTodo(vA.id, TodoKind.pay, 'Facture test');
    await controller.addRule(vB.id, PaperKind.payslip, DateTime(2026, 9));

    await controller.removeFolder(vA.id);

    expect(controller.folders.single.id, vB.id);
    expect(controller.data.rules.single.folderId, vB.id);
    expect(controller.data.papers, isEmpty);
    expect(controller.data.todos, isEmpty);
    expect(proofs.removed, ['photo.jpg']);
  });

  test('les à-faire se cochent, se trient et se retirent', () async {
    final vFolder = await controller.addFolder('Dossier test');
    await controller.addTodo(
      vFolder.id,
      TodoKind.pay,
      ' Facture test ',
      pDue: DateTime(2026, 12, 20),
    );
    await controller.addTodo(
      vFolder.id,
      TodoKind.appointment,
      'Chaudière test',
      pDue: DateTime(2026, 12, 10),
    );

    expect(controller.todosFor(vFolder.id).map((pItem) => pItem.title), [
      'Chaudière test',
      'Facture test',
    ]);

    await controller.setTodoDone(controller.todosFor(vFolder.id).first.id, pDone: true);

    expect(controller.todosFor(vFolder.id).single.title, 'Facture test');

    await controller.removeTodo(controller.todosFor(vFolder.id).single.id);

    expect(controller.data.todos, hasLength(1));
  });

  test('une règle se retire sans toucher aux papiers', () async {
    final vFolder = await controller.addFolder('Dossier test');
    await controller.addRule(vFolder.id, PaperKind.payslip, DateTime(2026, 9));
    await controller.addPaper(vFolder.id, PaperKind.payslip, DateTime(2026, 9));

    await controller.removeRule(controller.rulesFor(vFolder.id).single.id);

    expect(controller.rulesFor(vFolder.id), isEmpty);
    expect(controller.papersFor(vFolder.id), hasLength(1));
  });

  test('le chargement relit ce qui était rangé', () async {
    final vFirst = await controller.addFolder('Dossier test');
    await controller.addRule(vFirst.id, PaperKind.taxNotice, DateTime(2024), pTo: DateTime(2025));

    final vReloaded = PapersController(store, clock: () => fixedNow);
    await vReloaded.load();

    expect(vReloaded.folders.single.name, 'Dossier test');
    expect(vReloaded.rulesFor(vFirst.id).single.to, DateTime(2025));
  });
  test(
    'un dossier et une pièce d\'identité enregistrés portent leur date de modification',
    () async {
      final vFolder = await controller.addFolder('Dossier test');

      expect(vFolder.updatedAt, fixedNow);

      await controller.setFolderOwner(vFolder.id, 'frere');

      expect(controller.folderById(vFolder.id)?.ownerId, 'frere');
      expect(controller.folderById(vFolder.id)?.updatedAt, fixedNow);

      await controller.saveIdentity(
        IdentityDocument(id: 'i', folderId: vFolder.id, kind: IdentityKind.passport),
      );
      await controller.saveIdentity(
        IdentityDocument(id: 'i', folderId: vFolder.id, kind: IdentityKind.passport, label: 'bis'),
      );

      expect(store.saved.identities.single.updatedAt, fixedNow);
      expect(store.saved.identities.single.label, 'bis');
    },
  );

  test(
    'la banque d\'un relevé se lit sur son texte, une seule fois, et se corrige à la main',
    () async {
      final vFolder = await controller.addFolder('Dossier test');
      proofs
        ..text = 'Relevé de compte\nCIC\nwww.cic.fr'
        ..next = 'releve.jpg';
      await controller.addPaper(
        vFolder.id,
        PaperKind.bankStatement,
        DateTime(2026, 9),
        pSource: ProofSource.camera,
      );
      for (var vAt = 0; vAt < 6; vAt++) {
        await Future<void>.delayed(Duration.zero);
      }

      expect(controller.papersFor(vFolder.id).single.bank, 'cic');

      final vId = controller.papersFor(vFolder.id).single.id;
      await controller.setPaperBank(vId, StatementBank.lcl);

      expect(controller.papersFor(vFolder.id).single.bank, 'lcl');

      await controller.setPaperBank(vId, StatementBank.unknown);
      final vSearched = proofs.searched.length;
      await controller.detectBanks(vFolder.id);

      // Déjà cherchée pendant la séance : le relevé n'est pas relu, la banque reste à choisir
      expect(controller.papersFor(vFolder.id).single.bank, isNull);
      expect(proofs.searched, hasLength(vSearched));
    },
  );

  test('le compte d\'un relevé se lit sur son texte, sans écraser un nom choisi', () async {
    final vFolder = await controller.addFolder('Dossier compte');
    proofs
      ..text = 'Société Générale\nRELEVÉ DE COMPTE COURANT N° 00012345678'
      ..next = 'releve.jpg';
    await controller.addPaper(
      vFolder.id,
      PaperKind.bankStatement,
      DateTime(2026, 9),
      pSource: ProofSource.camera,
    );
    for (var vAt = 0; vAt < 6; vAt++) {
      await Future<void>.delayed(Duration.zero);
    }

    final vPaper = controller.papersFor(vFolder.id).single;
    expect(vPaper.bank, 'societe-generale');
    expect(vPaper.account, 'Compte courant 00012345678');

    await controller.setPaperAccount(vPaper.id, 'Mon compte');
    await controller.detectBanks(vFolder.id);

    expect(controller.papersFor(vFolder.id).single.account, 'Mon compte');
  });
}
