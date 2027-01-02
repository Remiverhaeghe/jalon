import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/agenda.dart';
import 'package:jalon/logic/identity_documents.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/loans.dart';
import 'package:jalon/logic/net_worth.dart';
import 'package:jalon/state/holding_costs_store.dart';
import 'package:jalon/state/holdings_store.dart';
import 'package:jalon/state/loans_store.dart';
import 'package:jalon/logic/paper_reader.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/payslip_job.dart';
import 'package:jalon/logic/payslips.dart';
import 'package:jalon/logic/rental_lease.dart';
import 'package:jalon/logic/rental.dart';
import 'package:jalon/logic/retirement.dart';
import 'package:jalon/state/retirement_store.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/state/energy_cheque_store.dart';
import 'package:jalon/state/job_store.dart';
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

  test('un chèque énergie crée son échéance au 31 mars, retirée par annuler', () async {
    final vSetup = await _setup();
    final vItems = ItemsController(MemoryItemStore([]), clock: () => DateTime(2026, 12, 6));
    await vItems.load();
    final vUndo = <Future<void> Function()>[];
    const vLetter = "Le chèque énergie\nPour votre foyer, son montant s'élève à 50 euros.";

    await fillFromPaper(
      pSettings: vSetup.settings,
      pPapers: vSetup.papers,
      pItems: vItems,
      pPaper: vSetup.paper(PaperKind.energyCheque),
      pReading: readPaper(vLetter, vSetup.papers.folders),
      pFolders: vSetup.papers.folders,
      pEnergyChequeTitle: (pCents) => 'Chèque de $pCents',
      pChequeReminderName: (pCents) => 'À utiliser $pCents',
      pUndo: vUndo,
    );

    final vReminder = vItems.allItems.single;
    expect(vReminder.id, 'cheque-p');
    expect(warrantyEnd(vReminder), DateTime(2027, 3, 31));

    await runUndo(vUndo);

    expect(vItems.allItems, isEmpty);
  });

  test('une facture de téléphone est contrôlée comme une facture d\'énergie', () async {
    final vSetup = await _setup();
    const vBill = '''
Facture mobile
Total HT                        10,00 €
TVA                              2,00 €
Total TTC                       12,00 €
''';

    final vDone = await fillFromPaper(
      pSettings: vSetup.settings,
      pPapers: vSetup.papers,
      pPaper: vSetup.paper(PaperKind.phoneBill),
      pReading: readPaper(vBill, vSetup.papers.folders),
      pFolders: vSetup.papers.folders,
    );

    expect(vDone, contains(PaperFill.billChecked));
    expect(vSetup.settings.chequeBook.checks.values.single, isTrue);
    expect(vSetup.settings.chequeBook.deductions, isEmpty);
  });

  test('une facture bien plus chère que l\'abonnement ouvre un à-faire de hausse', () async {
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

    await fillFromPaper(
      pSettings: vSetup.settings,
      pPapers: vSetup.papers,
      pItems: vItems,
      pPaper: vSetup.paper(PaperKind.energyBill),
      pReading: readPaper(vText, vSetup.papers.folders),
      pFolders: vSetup.papers.folders,
      pPriceRiseTitle: (pVendor, pBefore, pAfter, pPercent) => '$pVendor +$pPercent',
    );

    expect(vSetup.papers.todosFor(vSetup.folder.id).single.title, 'Engie Exemple +204');
  });

  test('la date limite du courrier du chèque fixe l\'échéance', () async {
    final vSetup = await _setup();
    final vItems = ItemsController(MemoryItemStore([]), clock: () => DateTime(2026, 12, 6));
    await vItems.load();
    const vLetter =
        "Le chèque énergie\nSon montant s'élève à 50 euros. À utiliser jusqu'au 30 avril 2027.";

    await fillFromPaper(
      pSettings: vSetup.settings,
      pPapers: vSetup.papers,
      pItems: vItems,
      pPaper: vSetup.paper(PaperKind.energyCheque),
      pReading: readPaper(vLetter, vSetup.papers.folders),
      pFolders: vSetup.papers.folders,
      pEnergyChequeTitle: (pCents) => 'Chèque',
      pChequeReminderName: (pCents) => 'À utiliser',
    );

    expect(warrantyEnd(vItems.allItems.single), DateTime(2027, 4, 30));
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

  test('une facture sans abonnement connu en crée un, et annuler le retire', () async {
    final vSetup = await _setup();
    final vItems = ItemsController(MemoryItemStore([]), clock: () => DateTime(2026, 12, 6));
    await vItems.load();
    final vUndo = <Future<void> Function()>[];
    const vText = '''
Orange Exemple
Facture du 05/11/2026
Net à payer 19,99 €
''';

    final vDone = await fillFromPaper(
      pSettings: vSetup.settings,
      pPapers: vSetup.papers,
      pItems: vItems,
      pPaper: vSetup.paper(PaperKind.phoneBill),
      pReading: readPaper(vText, vSetup.papers.folders),
      pFolders: vSetup.papers.folders,
      pUndo: vUndo,
    );

    expect(vDone, {PaperFill.invoiceItem});
    expect(vItems.allItems.single.amountCents, 1999);
    expect(vItems.allItems.single.renewal, DateTime(2026, 12, 5));

    await runUndo(vUndo);

    expect(vItems.allItems, isEmpty);
  });

  test('une estimation de retraite met à jour le plan saisi, et annuler le rend', () async {
    final vSetup = await _setup();
    const vPlan = RetirementPlan(incomeCents: 300000, pensionCents: 100000, yearsLeft: 20);
    await vSetup.settings.setRetirementPlan(vPlan);
    final vUndo = <Future<void> Function()>[];
    const vText = '''
Estimation retraite
Montant mensuel brut estimé : 1 450,00 €
Votre départ en 2060
''';

    final vDone = await fillFromPaper(
      pSettings: vSetup.settings,
      pPapers: vSetup.papers,
      pPaper: vSetup.paper(PaperKind.pensionStatement),
      pReading: readPaper(vText, vSetup.papers.folders),
      pFolders: vSetup.papers.folders,
      pUndo: vUndo,
    );

    expect(vDone, {PaperFill.pension});
    expect(vSetup.settings.retirementPlan!.pensionCents, 145000);
    expect(vSetup.settings.retirementPlan!.incomeCents, 300000);

    await runUndo(vUndo);

    expect(vSetup.settings.retirementPlan!.pensionCents, 100000);
  });

  test('une quittance de loyer note le loyer reçu du bail nommé, et annuler le retire', () async {
    final vSetup = await _setup();
    await vSetup.settings.setRental(
      RentalData(
        leases: [
          RentalLease(
            unitId: 'u1',
            tenant: 'Camille Exemple',
            start: DateTime(2026),
            rentCents: 65000,
          ),
        ],
      ),
    );
    final vUndo = <Future<void> Function()>[];
    const vText = '''
Quittance de loyer de novembre 2026
Locataire : Camille Exemple
Loyer : 650,00 €
Charges : 50,00 €
''';

    final vDone = await fillFromPaper(
      pSettings: vSetup.settings,
      pPapers: vSetup.papers,
      pPaper: vSetup.paper(PaperKind.rentReceipt),
      pReading: readPaper(vText, vSetup.papers.folders),
      pFolders: vSetup.papers.folders,
      pUndo: vUndo,
    );

    expect(vDone, {PaperFill.rentPayment});
    final vPay = vSetup.settings.rental.payments.single;
    expect(
      (vPay.unitId, vPay.month, vPay.rentCents, vPay.chargesCents),
      ('u1', DateTime(2026, 11), 65000, 5000),
    );

    await runUndo(vUndo);

    expect(vSetup.settings.rental.payments, isEmpty);
  });

  test('une estimation crée le plan de retraite d\'après le dernier bulletin', () async {
    final vSetup = await _setup();
    await vSetup.settings.setPayslip(
      PayslipFacts(period: DateTime(2026, 10), netCents: 280000, ownerId: vSetup.folder.ownerId),
    );
    final vUndo = <Future<void> Function()>[];
    const vText = '''
Estimation retraite
Montant mensuel brut estimé : 1 450,00 €
Votre départ en 2050
''';

    final vDone = await fillFromPaper(
      pSettings: vSetup.settings,
      pPapers: vSetup.papers,
      pPaper: vSetup.paper(PaperKind.pensionStatement),
      pReading: readPaper(vText, vSetup.papers.folders),
      pFolders: vSetup.papers.folders,
      pUndo: vUndo,
    );

    expect(vDone, {PaperFill.pension});
    expect(vSetup.settings.retirementPlan!.incomeCents, 280000);
    expect(vSetup.settings.retirementPlan!.pensionCents, 145000);

    await runUndo(vUndo);

    expect(vSetup.settings.retirementPlan, isNull);
  });

  test('un bulletin au coefficient différent de celui connu ouvre un à-faire', () async {
    final vSetup = await _setup();
    await vSetup.settings.setJob(
      vSetup.folder.ownerId,
      JobFacts(asOf: DateTime(2026, 1), coefficient: '120'),
    );
    const vText = '''
BULLETIN DE SALAIRE
Période : Novembre 2026
Coefficient : 130
          Salaire de base           151.67    12.3456    1 872.34
''';

    await fillFromPaper(
      pSettings: vSetup.settings,
      pPapers: vSetup.papers,
      pPaper: vSetup.paper(PaperKind.payslip),
      pReading: readPaper(vText, vSetup.papers.folders),
      pFolders: vSetup.papers.folders,
      pCoefficientTitle: (pNow, pBefore) => 'Coefficient $pNow au lieu de $pBefore',
    );

    expect(vSetup.papers.todosFor(vSetup.folder.id).map((pTodo) => pTodo.title), [
      'Coefficient 130 au lieu de 120',
    ]);
  });

  test('un chèque énergie ajoute un à-faire avec son montant, une seule fois', () async {
    final vSetup = await _setup();
    const vText = '''
Le chèque énergie
Pour votre foyer, son montant s'élève à 150 euros.
''';
    final vUndo = <Future<void> Function()>[];

    Future<Set<PaperFill>> fill() => fillFromPaper(
      pSettings: vSetup.settings,
      pPapers: vSetup.papers,
      pPaper: vSetup.paper(PaperKind.energyCheque),
      pReading: readPaper(vText, vSetup.papers.folders),
      pFolders: vSetup.papers.folders,
      pEnergyChequeTitle: (pCents) => 'Chèque de $pCents',
      pUndo: vUndo,
    );

    expect(await fill(), {PaperFill.energyCheque});
    expect(vSetup.papers.todosFor(vSetup.folder.id).map((pTodo) => pTodo.title), [
      'Chèque de 15000',
    ]);
    expect(await fill(), isEmpty);

    await runUndo(vUndo);

    expect(vSetup.papers.todosFor(vSetup.folder.id), isEmpty);
  });

  test(
    'une facture d\'énergie cohérente le dit et ajoute la déduction du chèque au suivi',
    () async {
      final vSetup = await _setup();
      const vBill = '''
Facture d'électricité
Total HT                       100,00 €
TVA                             20,00 €
Total TTC                      120,00 €
Chèque énergie                 -50,00 €
Net à payer                     70,00 €
''';
      final vUndo = <Future<void> Function()>[];

      final vDone = await fillFromPaper(
        pSettings: vSetup.settings,
        pPapers: vSetup.papers,
        pPaper: vSetup.paper(PaperKind.energyBill),
        pReading: readPaper(vBill, vSetup.papers.folders),
        pFolders: vSetup.papers.folders,
        pBillIncoherentTitle: () => 'Facture à vérifier',
        pUndo: vUndo,
      );

      expect(vDone, contains(PaperFill.billChecked));
      expect(vSetup.settings.chequeBook.deductions.single.cents, 5000);
      expect(vSetup.settings.chequeBook.checks.values.single, isTrue);
      expect(vSetup.papers.todosFor(vSetup.folder.id), isEmpty);

      await runUndo(vUndo);

      expect(vSetup.settings.chequeBook.deductions, isEmpty);
      expect(vSetup.settings.chequeBook.checks, isEmpty);
    },
  );

  test('une facture dont les totaux sont faux ouvre un à-faire', () async {
    final vSetup = await _setup();
    const vBill = '''
Facture d'électricité
Total HT                       100,00 €
TVA                             20,00 €
Total TTC                      130,00 €
''';

    final vDone = await fillFromPaper(
      pSettings: vSetup.settings,
      pPapers: vSetup.papers,
      pPaper: vSetup.paper(PaperKind.energyBill),
      pReading: readPaper(vBill, vSetup.papers.folders),
      pFolders: vSetup.papers.folders,
      pBillIncoherentTitle: () => 'Facture à vérifier',
    );

    expect(vDone, isNot(contains(PaperFill.billChecked)));
    expect(vSetup.papers.todosFor(vSetup.folder.id).single.title, 'Facture à vérifier');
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

  const lifeText = '''
Relevé annuel de situation de votre contrat fictif
= Valeur de votre épargne au 31/12/2025 12 345,67 €
''';

  test(
    'un relevé d\'assurance vie reprend aussi le total versé, les frais et la date d\'effet',
    () async {
      final vSetup = await _setup();
      const vText = '''
Date d'effet : 12/03/2015
Total des versements : 15 000,00 €
Frais de gestion : 0,85 %
Frais sur versements : 2,00 %
Fonds en euros : 12 000,00 €
Unités de compte : 8 000,00 €
= Valeur de votre épargne au 31/12/2025 20 000,00 €
''';
      Future<Set<PaperFill>> fill() => fillFromPaper(
        pSettings: vSetup.settings,
        pPapers: vSetup.papers,
        pPaper: vSetup.paper(PaperKind.lifeInsurance),
        pReading: readPaper(vText, vSetup.papers.folders),
        pFolders: vSetup.papers.folders,
        pHoldingName: 'Assurance vie',
      );

      expect(await fill(), {PaperFill.holding, PaperFill.holdingCosts});
      final vCosts = vSetup.settings.holdingCosts.single;
      expect(vCosts.investedCents, 1500000);
      expect(vCosts.annualFeeBp, 85);
      expect(vCosts.entryFeesCents, 30000);
      expect(vCosts.euroPercent, 60);
      expect(vSetup.settings.holdings.single.openedOn, DateTime(2015, 3, 12));
      expect(await fill(), isEmpty);
    },
  );

  test('un relevé d\'assurance vie crée le placement bloqué, puis le met à jour', () async {
    final vSetup = await _setup();
    final vUndo = <Future<void> Function()>[];
    Future<Set<PaperFill>> fill(String pText) => fillFromPaper(
      pSettings: vSetup.settings,
      pPapers: vSetup.papers,
      pPaper: vSetup.paper(PaperKind.lifeInsurance),
      pReading: readPaper(pText, vSetup.papers.folders),
      pFolders: vSetup.papers.folders,
      pHoldingName: 'Assurance vie',
      pUndo: vUndo,
    );

    expect(await fill(lifeText), {PaperFill.holding});
    final vHolding = vSetup.settings.holdings.single;
    expect(vHolding.cents, 1234567);
    expect(vHolding.kind, HoldingKind.blocked);
    expect(vHolding.ownerId, 'marc');

    expect(await fill(lifeText.replaceAll('12 345,67', '13 000,00')), {PaperFill.holding});
    expect(vSetup.settings.holdings.single.cents, 1300000);

    expect(await fill(lifeText.replaceAll('12 345,67', '13 000,00')), isEmpty);

    await runUndo(vUndo);
    expect(vSetup.settings.holdings, isEmpty);
  });

  test('sans nom de placement donné, aucun placement n\'est créé', () async {
    final vSetup = await _setup();

    final vDone = await vSetup.fill(PaperKind.lifeInsurance, lifeText);

    expect(vDone, isEmpty);
    expect(vSetup.settings.holdings, isEmpty);
  });

  const taxText = '''
Avis de taxes foncières
  NORD  Somme à payer
  VILLE  1 234,56 €
  Date limite de paiement : 15/10/2026
Les progressions de ces taux sont les suivantes pour 2026 :
''';

  test(
    'un avis de taxe foncière ajoute un à-faire « payer » avec sa date limite, une seule fois',
    () async {
      final vSetup = await _setup();
      final vUndo = <Future<void> Function()>[];
      Future<Set<PaperFill>> fill() => fillFromPaper(
        pSettings: vSetup.settings,
        pPapers: vSetup.papers,
        pPaper: vSetup.paper(PaperKind.taxNotice),
        pReading: readPaper(taxText, vSetup.papers.folders),
        pFolders: vSetup.papers.folders,
        pBillTitle: (pBill) => 'Taxe ${pBill.year} ${pBill.cents}',
        pUndo: vUndo,
      );

      expect(await fill(), {PaperFill.bill});
      final vTodo = vSetup.papers.todosFor(vSetup.folder.id).single;
      expect(vTodo.title, 'Taxe 2026 123456');
      expect(vTodo.kind, TodoKind.pay);
      expect(vTodo.due, DateTime(2026, 10, 15));

      expect(await fill(), isEmpty);
      expect(vSetup.papers.todosFor(vSetup.folder.id), hasLength(1));

      await runUndo(vUndo);
      expect(vSetup.papers.todosFor(vSetup.folder.id), isEmpty);
    },
  );

  const loanText = '''
 CIC IMMO Prêt modulable 11111 22222 33333333333
 Crédit accordé :            100000,00 EUR
 Taux fixe actuel (hors assurance) :        2,50 %
     05/01/2027        90000,00        300,00        195,00        5,00        500,00
     05/02/2027        89700,00        301,00        194,00        5,00        500,00
''';

  test('un tableau d\'amortissement crée le crédit, puis le met à jour sans doublon', () async {
    final vSetup = await _setup();
    final vUndo = <Future<void> Function()>[];
    Future<Set<PaperFill>> fill(String pText) => fillFromPaper(
      pSettings: vSetup.settings,
      pPapers: vSetup.papers,
      pPaper: vSetup.paper(PaperKind.other),
      pReading: readPaper(pText, vSetup.papers.folders),
      pFolders: vSetup.papers.folders,
      pUndo: vUndo,
    );

    expect(await fill(loanText), {PaperFill.loan});
    final vLoan = vSetup.settings.loans.single;
    expect(vLoan.name, 'CIC IMMO Prêt modulable');
    expect(vLoan.principalCents, 9000000);
    expect(vLoan.months, 2);

    expect(await fill(loanText), isEmpty);
    expect(await fill(loanText.replaceAll('2,50 %', '2,40 %')), {PaperFill.loan});
    expect(vSetup.settings.loans.single.rateBp, 240);
    expect(vSetup.settings.loans, hasLength(1));

    await runUndo(vUndo);
    expect(vSetup.settings.loans, isEmpty);
  });

  const offerText = '''
 OFFRE DE PRÊT (fictive)
 Montant du prêt : 90 000,00 €
 Frais de dossier : 900,00 €
 Assurance emprunteur : garantie jusqu'au 05/02/2027
''';

  test('une offre de prêt complète le crédit de même capital, sans en créer', () async {
    final vSetup = await _setup();
    final vUndo = <Future<void> Function()>[];
    Future<Set<PaperFill>> fill(String pText) => fillFromPaper(
      pSettings: vSetup.settings,
      pPapers: vSetup.papers,
      pPaper: vSetup.paper(PaperKind.other),
      pReading: readPaper(pText, vSetup.papers.folders),
      pFolders: vSetup.papers.folders,
      pUndo: vUndo,
    );

    expect(await fill(offerText), isEmpty);
    expect(vSetup.settings.loans, isEmpty);

    await fill(loanText);
    expect(await fill(offerText), {PaperFill.loanContract});
    final vLoan = vSetup.settings.loans.single;
    expect(vLoan.fileFeesCents, 90000);
    expect(vLoan.insuranceEnd, DateTime(2027, 2, 5));
    expect(Loan.fromJson(vLoan.toJson())!.insuranceEnd, DateTime(2027, 2, 5));
    expect(Loan.fromJson(vLoan.toJson())!.fileFeesCents, 90000);

    expect(await fill(offerText), isEmpty);

    await runUndo(vUndo);
    expect(vSetup.settings.loans, isEmpty);
  });

  test('une offre de prêt crée aussi le rappel de fin d\'assurance, une seule fois', () async {
    final vSetup = await _setup();
    final vItems = ItemsController(MemoryItemStore(), clock: () => DateTime(2026, 12, 6));
    await vItems.load();
    final vUndo = <Future<void> Function()>[];
    Future<Set<PaperFill>> fill(String pText) => fillFromPaper(
      pSettings: vSetup.settings,
      pPapers: vSetup.papers,
      pPaper: vSetup.paper(PaperKind.other),
      pReading: readPaper(pText, vSetup.papers.folders),
      pFolders: vSetup.papers.folders,
      pItems: vItems,
      pLoanInsuranceEndName: (pLoan) => 'Fin d\'assurance : $pLoan',
      pUndo: vUndo,
    );

    await fill(loanText);
    expect(await fill(offerText), {PaperFill.loanContract});
    final vReminder = vItems.allItems.single;
    expect(vReminder.name, contains('CIC IMMO'));
    expect(vReminder.remindDays, [90, 30]);

    expect(await fill(offerText), isEmpty);
    expect(vItems.allItems, hasLength(1));

    await runUndo(vUndo);
    expect(vItems.allItems, isEmpty);
  });

  const homeText = '''
 CONTRAT HABITATION
 CONDITIONS PARTICULIERES
 Date d'échéance annuelle :    10 août
 Total annuel                  345,67 €
''';

  test('une assurance habitation crée l\'abonnement annuel, puis le met à jour', () async {
    final vSetup = await _setup();
    final vItems = ItemsController(MemoryItemStore(), clock: () => DateTime(2026, 12, 6));
    await vItems.load();
    final vUndo = <Future<void> Function()>[];
    Future<Set<PaperFill>> fill(String pText) => fillFromPaper(
      pSettings: vSetup.settings,
      pPapers: vSetup.papers,
      pPaper: vSetup.paper(PaperKind.insuranceCertificate),
      pReading: readPaper(pText, vSetup.papers.folders),
      pFolders: vSetup.papers.folders,
      pItems: vItems,
      pHomeInsuranceName: 'Assurance habitation',
      pUndo: vUndo,
    );

    expect(await fill(homeText), {PaperFill.homeInsurance});
    final vItem = vItems.allItems.single;
    expect(vItem.name, 'Assurance habitation');
    expect(vItem.amountCents, 34567);
    expect(vItem.period, BillingPeriod.yearly);
    expect(vItem.renewal, DateTime(2027, 8, 10));
    expect(vItem.noticeDays, 60);

    expect(await fill(homeText), isEmpty);
    expect(await fill(homeText.replaceAll('345,67', '360,00')), {PaperFill.homeInsurance});
    expect(vItems.allItems.single.amountCents, 36000);

    await runUndo(vUndo);
    await runUndo(vUndo);
    expect(vItems.allItems, isEmpty);
  });

  const refundText = '''
Impôt et prélèvements sociaux sur les revenus de 2025
Impôt sur le revenu
                 Somme qui vous est remboursée
                                   1 234,00 €
Vous n'avez plus rien à payer au titre des revenus de 2025.
Vous serez remboursé par virement le 20/08/2026
''';

  test('le solde d\'un avis d\'impôt ajoute un à-faire de remboursement, une seule fois', () async {
    final vSetup = await _setup();
    final vUndo = <Future<void> Function()>[];
    Future<Set<PaperFill>> fill() => fillFromPaper(
      pSettings: vSetup.settings,
      pPapers: vSetup.papers,
      pPaper: vSetup.paper(PaperKind.taxNotice),
      pReading: readPaper(refundText, vSetup.papers.folders),
      pFolders: vSetup.papers.folders,
      pSettlementTitle: (pSettlement) => 'Impôt ${pSettlement.year} ${pSettlement.cents}',
      pUndo: vUndo,
    );

    expect(await fill(), {PaperFill.settlement});
    final vTodo = vSetup.papers.todosFor(vSetup.folder.id).single;
    expect(vTodo.title, 'Impôt 2025 123400');
    expect(vTodo.kind, TodoKind.other);
    expect(vTodo.due, DateTime(2026, 8, 20));

    expect(await fill(), isEmpty);

    await runUndo(vUndo);
    expect(vSetup.papers.todosFor(vSetup.folder.id), isEmpty);
  });

  test(
    'une carte grise crée la voiture de la personne, un contrôle technique la met à jour',
    () async {
      final vSetup = await _setup();
      const vCard =
          "Certificat d'immatriculation\nB Date de 1ère immatriculation du véhicule 15/03/2018\n"
          'D.1 Marque MARQUE-TEST\nD.3 Dénomination commerciale MODELE UN\n'
          "P.3 Type de carburant ou source d'énergie ES\n";
      final vUndo = <Future<void> Function()>[];

      final vFirst = await fillFromPaper(
        pSettings: vSetup.settings,
        pPapers: vSetup.papers,
        pPaper: vSetup.paper(PaperKind.carPaper),
        pReading: readPaper(vCard, vSetup.papers.folders),
        pFolders: vSetup.papers.folders,
        pUndo: vUndo,
      );

      expect(vFirst, contains(PaperFill.car));
      final vCar = vSetup.settings.cars.single;
      expect(vCar.ownerId, 'marc');
      expect(vCar.firstRegistration, DateTime(2018, 3, 15));

      final vSecond = await vSetup.fill(
        PaperKind.carPaper,
        'Procès-verbal de contrôle technique\nDate du contrôle : 10/06/2025',
      );
      expect(vSecond, contains(PaperFill.car));
      expect(vSetup.settings.cars.single.lastInspection, DateTime(2025, 6, 10));

      // Le même contrôle relu ne change plus rien
      expect(
        await vSetup.fill(
          PaperKind.carPaper,
          'Procès-verbal de contrôle technique\nDate du contrôle : 10/06/2025',
        ),
        isNot(contains(PaperFill.car)),
      );

      await runUndo(vUndo);
      expect(vSetup.settings.cars, isEmpty);
    },
  );

  test('un relevé de PEE crée le placement, un relevé plus récent le met à jour', () async {
    final vSetup = await _setup();

    final vFirst = await vSetup.fill(
      PaperKind.savingsStatement,
      'Relevé de compte PEE\nSituation au 30/06/2026\nTotal de votre épargne : 1 000,00 €',
    );
    expect(vFirst, contains(PaperFill.savings));
    expect(vSetup.settings.holdings.single.name, 'PEE');
    expect(vSetup.settings.holdings.single.cents, 100000);

    await vSetup.fill(
      PaperKind.savingsStatement,
      'Relevé de compte PEE\nSituation au 31/12/2026\nTotal de votre épargne : 1 200,00 €',
    );
    expect(vSetup.settings.holdings.single.cents, 120000);

    // Un relevé plus ancien ne reprend pas la main
    await vSetup.fill(
      PaperKind.savingsStatement,
      'Relevé de compte PEE\nSituation au 30/06/2026\nTotal de votre épargne : 900,00 €',
    );
    expect(vSetup.settings.holdings.single.cents, 120000);
  });

  test('une attestation d\'assurance auto crée un abonnement annuel, annulable', () async {
    final vSetup = await _setup();
    final vItems = ItemsController(MemoryItemStore([]), clock: () => DateTime(2026, 12, 6));
    await vItems.load();
    final vUndo = <Future<void> Function()>[];
    const vText = '''
Assureur Exemple
Attestation d'assurance automobile
Facture du 05/11/2026
Net à payer 480,00 €
''';

    final vDone = await fillFromPaper(
      pSettings: vSetup.settings,
      pPapers: vSetup.papers,
      pItems: vItems,
      pPaper: vSetup.paper(PaperKind.carInsurance),
      pReading: readPaper(vText, vSetup.papers.folders),
      pFolders: vSetup.papers.folders,
      pUndo: vUndo,
    );

    expect(vDone, contains(PaperFill.invoiceItem));
    expect(vItems.allItems.single.period, BillingPeriod.yearly);
    expect(vItems.allItems.single.renewal, DateTime(2027, 11, 5));

    for (final vBack in vUndo.reversed) {
      await vBack();
    }

    expect(vItems.allItems, isEmpty);
  });

  test(
    'un contrat d\'abonnement complète le préavis et le rythme, et annuler les retire',
    () async {
      final vSetup = await _setup();
      final vItems = ItemsController(
        MemoryItemStore([sampleSubscription(pName: 'Orange Exemple')]),
        clock: () => DateTime(2026, 12, 6),
      );
      await vItems.load();
      final vUndo = <Future<void> Function()>[];
      const vText = '''
Orange Exemple SAS
Contrat d'abonnement
Durée d'engagement de 12 mois, reconduction tacite
Résiliation avec un préavis de 1 mois
''';
      final vReading = readPaper(vText, vSetup.papers.folders);

      expect(vReading.kind, PaperKind.subscriptionContract);

      final vDone = await fillFromPaper(
        pSettings: vSetup.settings,
        pPapers: vSetup.papers,
        pItems: vItems,
        pPaper: vSetup.paper(PaperKind.subscriptionContract),
        pReading: vReading,
        pFolders: vSetup.papers.folders,
        pUndo: vUndo,
      );

      expect(vDone, contains(PaperFill.subscriptionContract));
      expect(vItems.allItems.single.noticeDays, 30);

      for (final vBack in vUndo.reversed) {
        await vBack();
      }

      expect(vItems.allItems.single.noticeDays, isNull);
    },
  );
}
