import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/rental.dart';
import 'package:jalon/logic/rental_lease.dart';
import 'package:jalon/net/pc_link.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/logic/custom_categories.dart';
import 'package:jalon/logic/statement_categories.dart';
import 'package:jalon/storage/file_sharer.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/storage/pc_bridge_store.dart';
import 'package:jalon/logic/pc_bridge.dart';
import 'package:jalon/storage/pdf_ocr.dart';
import 'package:jalon/storage/pdf_text.dart';
import 'package:jalon/storage/proof_store.dart';
import 'package:jalon/storage/text_clipboard.dart';
import 'package:jalon/ui/statements_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';
import 'backup_pc_test.dart' show MemoryPcLink;

String _csv() {
  final vRows = ['Date;Libellé;Montant'];
  for (var vMonth = 8; vMonth <= 11; vMonth++) {
    vRows.add('05/$vMonth/2026;PRLV SEPA Streaming Test;-13,49');
    vRows.add('10/$vMonth/2026;CARTE Carrefour Test;-${40 + vMonth},00');
  }
  vRows.add('01/11/2026;VIR Salaire Test;2100,00');

  return vRows.join('\n');
}

Uint8List _bytes(String pText) => Uint8List.fromList(utf8.encode(pText));

Uint8List _pdf() => Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2d, 0x31]);

Future<ItemsController> _open(
  WidgetTester pTester,
  BytesFilePicker pPick, {
  BytesFilesPicker? pPickMany,
  PdfTextReader? pReader,
  PdfOcrReader? pOcr,
  SettingsController? pSettings,
  FileSharer? pSharer,
  TextClipboard? pClipboard,
  bool pCollapse = false,
  PcBridgeStore? pPcStore,
  PcLink? pPcLink,
}) async {
  final vItems = ItemsController(MemoryItemStore([]), clock: () => fixedNow);
  await vItems.load();
  pTester.view.physicalSize = const Size(800, 3200);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await pTester.pumpWidget(
    localized(
      StatementsScreen(
        items: vItems,
        settings: pSettings,
        collapseDetail: pCollapse,
        pcBridge: pPcStore,
        pcLink: pPcLink ?? MemoryPcLink(),
        sharer: pSharer ?? MemoryFileSharer(),
        sealIterations: 1000,
        clipboard: pClipboard ?? MemoryClipboard(),
        pickFile: pPick,
        pickFiles:
            pPickMany ??
            () async {
              final vBytes = await pPick();

              return vBytes == null ? const [] : [vBytes];
            },
        pdfReader: pReader ?? (_) => throw StateError('pas de PDF'),
        ocrReader: pOcr ?? (_) async => null,
      ),
    ),
  );

  return vItems;
}

const _pcReady = PcBridge(host: '192.168.1.20', token: 'jeton-fictif');

void main() {
  testWidgets('sans pont PC, pas de bouton « Récupérer du PC »', (pTester) async {
    await _open(pTester, () async => null);

    expect(find.byKey(const Key('statements-from-pc')), findsNothing);
  });

  testWidgets('les relevés posés sur le PC se récupèrent et s\'analysent', (pTester) async {
    final vLink = MemoryPcLink()..box['releve.csv'] = _csv();
    await _open(pTester, () async => null, pPcStore: MemoryPcBridgeStore(_pcReady), pPcLink: vLink);
    await pTester.tap(find.byKey(const Key('statements-from-pc')));
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('pcbox-file-0')), findsOneWidget);
    await pTester.tap(find.byKey(const Key('pcbox-get')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('statements-more')), findsOneWidget);
    // Lu : le relevé quitte la boîte du PC pour son historique
    expect(vLink.box, isEmpty);
    expect(vLink.history.keys, ['releve.csv']);
  });

  testWidgets('un fichier décoché reste sur le PC, et annuler ne lit rien', (pTester) async {
    final vLink = MemoryPcLink()..box['releve.csv'] = _csv();
    await _open(pTester, () async => null, pPcStore: MemoryPcBridgeStore(_pcReady), pPcLink: vLink);
    await pTester.tap(find.byKey(const Key('statements-from-pc')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('pcbox-file-0')));
    await pTester.tap(find.byKey(const Key('pcbox-get')));
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('statements-more')), findsNothing);

    await pTester.tap(find.byKey(const Key('statements-from-pc')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('pcbox-cancel')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('statements-more')), findsNothing);
  });

  testWidgets('le bouton de vérification compte ce qui attend sur le PC, à la demande', (
    pTester,
  ) async {
    final vLink = MemoryPcLink()
      ..box['a.csv'] = _csv()
      ..box['b.csv'] = _csv();
    await _open(pTester, () async => null, pPcStore: MemoryPcBridgeStore(_pcReady), pPcLink: vLink);
    expect(find.text('2'), findsNothing);

    await pTester.tap(find.byKey(const Key('statements-pc-check')));
    await pTester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);

    vLink.boxError = 'jeton refusé par le récepteur';
    await pTester.tap(find.byKey(const Key('statements-pc-check')));
    await pTester.pumpAndSettle();

    expect(find.textContaining('jeton refusé'), findsOneWidget);
  });

  testWidgets('une récupération réussie allume le rond de la dernière récupération', (
    pTester,
  ) async {
    final vLink = MemoryPcLink()..box['releve.csv'] = _csv();
    await _open(pTester, () async => null, pPcStore: MemoryPcBridgeStore(_pcReady), pPcLink: vLink);
    expect(find.byKey(const Key('pc-fetch-light-fresh')), findsNothing);

    await pTester.tap(find.byKey(const Key('statements-from-pc')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('pcbox-get')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('pc-fetch-light-fresh')), findsOneWidget);
  });

  testWidgets('le rond d\'une ancienne récupération est orange', (pTester) async {
    await _open(
      pTester,
      () async => null,
      pPcStore: MemoryPcBridgeStore(
        _pcReady.withLastFetch(fixedNow.subtract(const Duration(days: 10))),
      ),
    );
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('pc-fetch-light-late')), findsOneWidget);
  });

  testWidgets('une boîte vide ou un refus du PC se disent en une phrase', (pTester) async {
    final vLink = MemoryPcLink();
    await _open(pTester, () async => null, pPcStore: MemoryPcBridgeStore(_pcReady), pPcLink: vLink);
    await pTester.tap(find.byKey(const Key('statements-from-pc')));
    await pTester.pumpAndSettle();
    expect(find.textContaining('a-envoyer'), findsOneWidget);

    vLink.boxError = 'jeton refusé par le récepteur';
    await pTester.tap(find.byKey(const Key('statements-from-pc')));
    await pTester.pumpAndSettle();

    expect(find.textContaining('jeton refusé'), findsOneWidget);
  });

  testWidgets('un PDF protégé par mot de passe le dit clairement', (pTester) async {
    await _open(
      pTester,
      () async => _pdf(),
      pReader: (_) => throw Exception('Cannot open an encrypted document'),
    );
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();

    expect(find.textContaining('mot de passe'), findsOneWidget);
  });

  testWidgets('un relevé scanné est lu par reconnaissance de texte, avec un avertissement', (
    pTester,
  ) async {
    await _open(pTester, () async => _pdf(), pReader: (_) => '  ', pOcr: (_) async => _csv());
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('statements-scanned')), findsOneWidget);
    expect(find.textContaining('aucun solde'), findsOneWidget);
    expect(find.text('Streaming test'), findsOneWidget);
  });

  testWidgets('un scan illisible donne le message habituel, sans avertissement', (pTester) async {
    await _open(pTester, () async => _pdf(), pReader: (_) => '');
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('statements-scanned')), findsNothing);
    expect(find.text('Aucune opération reconnue dans ce fichier.'), findsOneWidget);
  });

  testWidgets('le bloc « À retenir » donne la part gardée et les charges qui reviennent', (
    pTester,
  ) async {
    await _open(pTester, () async => _bytes(_csv()));
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('insights-title')), findsOneWidget);
    expect(find.byKey(const Key('insights-kept')), findsOneWidget);
    expect(find.byKey(const Key('insights-fixed')), findsOneWidget);
  });

  testWidgets('plusieurs relevés choisis d\'un coup sont lus ensemble', (pTester) async {
    await _open(pTester, () async => null, pPickMany: () async => [_bytes(_csv()), _bytes(_csv())]);
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('insights-title')), findsOneWidget);
    expect(find.byKey(const Key('tile-income')), findsOneWidget);
  });

  testWidgets('deux comptes rangés donnent une ligne chacun dans « Par compte »', (pTester) async {
    final vProofs = MemoryProofStore(next: 'r1.csv');
    final vPapers = PapersController(MemoryPaperStore(), proofs: vProofs, clock: () => fixedNow);
    final vFolder = await vPapers.addFolder('Banque test');
    await vPapers.addPaper(
      vFolder.id,
      PaperKind.bankStatement,
      DateTime(2026, 11),
      pSource: ProofSource.camera,
    );
    vProofs.next = 'r2.csv';
    await vPapers.addPaper(
      vFolder.id,
      PaperKind.bankStatement,
      DateTime(2026, 10),
      pSource: ProofSource.camera,
    );
    await vProofs.put('r1.csv', _bytes(_csv()));
    await vProofs.put('r2.csv', _bytes(_csv()));
    final vPapersList = vPapers.papersFor(vFolder.id);
    await vPapers.setPaperAccount(vPapersList.first.id, 'Compte courant 111');
    await vPapers.setPaperAccount(vPapersList.last.id, 'Compte joint 222');
    final vItems = ItemsController(MemoryItemStore([]), clock: () => fixedNow);
    await vItems.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);

    await pTester.pumpWidget(
      localized(StatementsScreen(items: vItems, papers: vPapers, sealIterations: 1000)),
    );
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('accounts-title')), findsOneWidget);
    expect(find.byKey(const Key('accounts-Compte courant 111')), findsOneWidget);
    expect(find.byKey(const Key('accounts-Compte joint 222')), findsOneWidget);
  });

  testWidgets('les plafonds dépassés des relevés rangés sont gardés pour l\'accueil', (
    pTester,
  ) async {
    final vProofs = MemoryProofStore(next: 'r1.csv');
    final vPapers = PapersController(MemoryPaperStore(), proofs: vProofs, clock: () => fixedNow);
    final vFolder = await vPapers.addFolder('Banque test');
    await vPapers.addPaper(
      vFolder.id,
      PaperKind.bankStatement,
      DateTime(2026, 11),
      pSource: ProofSource.camera,
    );
    await vProofs.put('r1.csv', _bytes(_csv()));
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setStatementBudget(StatementCategory.groceries, 1000);
    final vItems = ItemsController(MemoryItemStore([]), clock: () => fixedNow);
    await vItems.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);

    await pTester.pumpWidget(
      localized(
        StatementsScreen(items: vItems, papers: vPapers, settings: vSettings, sealIterations: 1000),
      ),
    );
    await pTester.pumpAndSettle();

    expect(vSettings.budgetAlerts.month, DateTime(2026, 11));
    expect(vSettings.budgetAlerts.alerts.single.category, StatementCategory.groceries);
  });

  testWidgets('un loyer retrouvé sur le relevé se note reçu d\'un geste', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setRental(
      const RentalData(
        units: [RentalUnit(id: 'v', name: 'Studio fictif')],
      ).withLease(
        RentalLease(
          unitId: 'v',
          tenant: 'Locataire fictif',
          start: DateTime(2026, 1, 1),
          rentCents: 65000,
          chargesCents: 5000,
        ),
      ),
    );
    const vCsv =
        'Date;Libellé;Montant\n03/11/2026;VIR Locataire Test;700,00\n'
        '10/11/2026;CARTE Carrefour Test;-45,00';
    await _open(pTester, () async => _bytes(vCsv), pSettings: vSettings);
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('statements-rent')), findsOneWidget);
    expect(find.text('Studio fictif'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('statements-rent')),
        matching: find.text('novembre 2026'),
      ),
      findsOneWidget,
    );

    await pTester.ensureVisible(find.byKey(const Key('statements-rent-apply')));
    await pTester.tap(find.byKey(const Key('statements-rent-apply')));
    await pTester.pumpAndSettle();

    final vPayment = vSettings.rental.payments.single;
    expect(vPayment.month, DateTime(2026, 11));
    expect(vPayment.receivedOn, DateTime(2026, 11, 3));
    expect(find.byKey(const Key('statements-rent')), findsNothing);
  });

  testWidgets('une taxe foncière retrouvée sur le relevé se note en dépense', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setRental(
      const RentalData(
        units: [RentalUnit(id: 'v', name: 'Studio fictif')],
      ),
    );
    const vCsv =
        'Date;Libellé;Montant\n15/10/2026;PRLV TAXE FONCIERE 2026;-800,00\n'
        '10/11/2026;CARTE Carrefour Test;-45,00';
    await _open(pTester, () async => _bytes(vCsv), pSettings: vSettings);
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('statements-expense')), findsOneWidget);

    await pTester.ensureVisible(find.byKey(const Key('statements-expense-apply')));
    await pTester.tap(find.byKey(const Key('statements-expense-apply')));
    await pTester.pumpAndSettle();

    final vExpense = vSettings.rental.expenses.single;
    expect(vExpense.kind, RentalExpenseKind.propertyTax);
    expect(vExpense.amountCents, 80000);
    expect(find.byKey(const Key('statements-expense')), findsNothing);
  });

  testWidgets('un relevé CSV : familles et paiement qui revient', (pTester) async {
    await _open(pTester, () async => _bytes(_csv()));
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();

    expect(find.text('Dépenses par famille'), findsOneWidget);
    expect(find.textContaining('Courses'), findsWidgets);
    expect(find.text('Streaming test'), findsOneWidget);
    expect(find.byKey(const Key('add-streaming test#1349')), findsOneWidget);
  });

  testWidgets('les pistes et la déclaration trimestrielle s\'affichent', (pTester) async {
    await _open(pTester, () async => _bytes(_csv()));
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();
    await pTester.scrollUntilVisible(
      find.byKey(const Key('quarterly-total')),
      300,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.text('Déclaration trimestrielle (Caf)'), findsOneWidget);
    expect(find.textContaining('2\u202f100,00'), findsWidgets);
    expect(find.byKey(const Key('quarterly-missing')), findsNothing);
    expect(find.byKey(const Key('advice-topCategory')), findsOneWidget);
  });

  testWidgets('proposer des plafonds les range dans les réglages', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await _open(pTester, () async => _bytes(_csv()), pSettings: vSettings);
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();
    await pTester.scrollUntilVisible(
      find.byKey(const Key('budgets-suggest')),
      300,
      scrollable: find.byType(Scrollable).first,
    );

    await pTester.tap(find.byKey(const Key('budgets-suggest')));
    await pTester.pumpAndSettle();

    expect(vSettings.statementBudgets[StatementCategory.groceries], 5000);
  });

  testWidgets('noter la déclaration trimestrielle la garde, et on peut la retirer', (
    pTester,
  ) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await _open(pTester, () async => _bytes(_csv()), pSettings: vSettings);
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();
    await pTester.scrollUntilVisible(
      find.byKey(const Key('declaration-note')),
      300,
      scrollable: find.byType(Scrollable).first,
    );

    await pTester.ensureVisible(find.byKey(const Key('declaration-note')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('declaration-note')));
    await pTester.pumpAndSettle();

    final vRecord = vSettings.declarations.single;
    expect(vRecord.firstMonth, DateTime(2026, 9));
    expect(vRecord.totalCents, 210000);
    expect(find.byKey(const Key('declaration-note')), findsNothing);

    await pTester.tap(find.byKey(Key('declaration-remove-${DateTime(2026, 9).toIso8601String()}')));
    await pTester.pumpAndSettle();

    expect(vSettings.declarations, isEmpty);
  });

  testWidgets('ajouter le paiement crée un abonnement', (pTester) async {
    final vItems = await _open(pTester, () async => _bytes(_csv()));
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('add-streaming test#1349')));
    await pTester.pumpAndSettle();

    expect(vItems.items.single.name, 'Streaming test');
    expect(vItems.items.single.amountCents, 1349);
    expect(find.text('Ajouté'), findsOneWidget);
    expect(find.byKey(const Key('add-streaming test#1349')), findsNothing);
  });

  testWidgets('un PDF est lu par l\'extracteur puis analysé', (pTester) async {
    final vText = [
      '${' ' * 184}Débit EUROS${' ' * 15}Crédit EUROS',
      ['${' ' * 47}03/11/2026 03/11/2026 PRLV SEPA Fibre Test'.padRight(194), '29,99'].join(),
    ].join('\n');
    await _open(pTester, () async => _pdf(), pReader: (_) => vText);
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();

    expect(find.text('Dépenses par famille'), findsOneWidget);
  });

  testWidgets('un PDF illisible donne un message', (pTester) async {
    await _open(pTester, () async => _pdf());
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();

    expect(find.textContaining('Ce PDF'), findsOneWidget);
    expect(find.text('Dépenses par famille'), findsNothing);
  });

  testWidgets('fichier sans opération reconnue', (pTester) async {
    await _open(pTester, () async => _bytes('rien;de;bon'));
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();

    expect(find.text('Aucune opération reconnue dans ce fichier.'), findsOneWidget);
  });

  testWidgets('choix annulé : rien ne change', (pTester) async {
    await _open(pTester, () async => null);
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();

    expect(find.text('Dépenses par famille'), findsNothing);
  });

  testWidgets('un PDF aux soldes concordants le dit', (pTester) async {
    String balance(String pKind, String pDate, String pAmount) =>
        ['${' ' * 80}SOLDE $pKind AU $pDate'.padRight(214 - pAmount.length), pAmount].join();
    final vText = [
      '${' ' * 184}Débit EUROS${' ' * 15}Crédit EUROS',
      balance('CREDITEUR', '31/10/2026', '100,00'),
      ['${' ' * 47}03/11/2026 03/11/2026 PRLV SEPA Fibre Test'.padRight(194), '29,99'].join(),
      balance('CREDITEUR', '30/11/2026', '70,01'),
    ].join('\n');
    await _open(pTester, () async => _pdf(), pReader: (_) => vText);
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();

    expect(find.textContaining('Soldes concordants'), findsOneWidget);
  });

  testWidgets('ajouter le même relevé ne double pas les opérations', (pTester) async {
    await _open(pTester, () async => _bytes(_csv()));
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();
    expect(find.textContaining('9 opérations lues'), findsOneWidget);
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();

    expect(find.textContaining('9 opérations lues'), findsOneWidget);
  });

  testWidgets('classer un commerçant inconnu le retient', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    final vCsv = ['Date;Libellé;Montant', '05/11/2026;Zorglub Test;-30,00'].join('\n');
    await _open(pTester, () async => _bytes(vCsv), pSettings: vSettings);
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('sort-zorglub test')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('category-leisure')));
    await pTester.pumpAndSettle();

    expect(vSettings.statementRules['zorglub test'], StatementCategory.leisure);
    expect(find.byKey(const Key('sort-zorglub test')), findsNothing);
  });

  testWidgets('créer une famille à soi pour un commerçant inconnu', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    addTearDown(() => applyCustomCategories(const []));
    final vCsv = ['Date;Libellé;Montant', '05/11/2026;Zorglub Test;-30,00'].join('\n');
    await _open(pTester, () async => _bytes(vCsv), pSettings: vSettings);
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('sort-zorglub test')));
    await pTester.pumpAndSettle();
    await pTester.ensureVisible(find.byKey(const Key('category-new')));
    await pTester.tap(find.byKey(const Key('category-new')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('custom-category-name')), 'Chat');
    await pTester.enterText(find.byKey(const Key('custom-category-words')), 'Véto, croquettes');
    await pTester.enterText(find.byKey(const Key('custom-category-budget')), '45,50');
    await pTester.tap(find.byKey(const Key('custom-category-save')));
    await pTester.pumpAndSettle();

    expect(vSettings.statementRules['zorglub test'], StatementCategory.custom1);
    expect(vSettings.customCategories.single.name, 'Chat');
    expect(vSettings.customCategories.single.words, ['veto', 'croquettes']);
    expect(vSettings.statementBudgets[StatementCategory.custom1], 4550);
  });

  testWidgets('un budget se fixe depuis la famille', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await _open(pTester, () async => _bytes(_csv()), pSettings: vSettings);
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();
    await pTester.scrollUntilVisible(
      find.byKey(const Key('category-row-groceries')),
      300,
      scrollable: find
          .byWidgetPredicate(
            (pWidget) => pWidget is Scrollable && pWidget.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await pTester.tap(find.byKey(const Key('category-row-groceries')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('budget-field')), '30');
    await pTester.tap(find.byKey(const Key('budget-save')));
    await pTester.pumpAndSettle();

    expect(vSettings.statementBudgets[StatementCategory.groceries], 3000);
    expect(find.textContaining('Budget 30,00\u00a0€'), findsOneWidget);
  });

  testWidgets('le dossier chiffré part du PC et s\'ouvre sur le téléphone', (pTester) async {
    final vSharer = MemoryFileSharer();
    await _open(pTester, () async => _bytes(_csv()), pSharer: vSharer);
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('statements-more')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('statements-export')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('pack-pass')), 'motdepasse1');
    await pTester.tap(find.byKey(const Key('pack-ok')));
    await pTester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await pTester.pumpAndSettle();

    final vFile = vSharer.shared.single;
    expect(vFile.name, 'jalon-releves-chiffre.json');
    expect(vFile.content, isNot(contains('Streaming')));

    // Autre appareil : le même fichier se rouvre avec le mot de passe
    await _open(pTester, () async => _bytes(vFile.content));
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('pack-pass')), 'motdepasse1');
    await pTester.tap(find.byKey(const Key('pack-ok')));
    await pTester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await pTester.pumpAndSettle();

    expect(find.text('Dépenses par famille'), findsOneWidget);
  });

  testWidgets('l\'export CSV partage les lignes lues', (pTester) async {
    final vSharer = MemoryFileSharer();
    await _open(pTester, () async => _bytes(_csv()), pSharer: vSharer);
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('statements-more')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('statements-export-csv')));
    await pTester.pumpAndSettle();

    expect(vSharer.shared.single.name, 'jalon-releves.csv');
    expect(vSharer.shared.single.content, startsWith('date;libelle;montant\n'));
  });

  testWidgets('mot de passe trop court ou faux : rien n\'est ouvert', (pTester) async {
    final vSharer = MemoryFileSharer();
    await _open(pTester, () async => _bytes(_csv()), pSharer: vSharer);
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('statements-more')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('statements-export')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('pack-pass')), 'court');
    await pTester.tap(find.byKey(const Key('pack-ok')));
    await pTester.pumpAndSettle();

    expect(vSharer.shared, isEmpty);
    expect(find.textContaining('8 caractères'), findsWidgets);
  });

  testWidgets('la proposition d\'épargne et le tableau mois par mois s\'affichent', (
    pTester,
  ) async {
    await _open(pTester, () async => _bytes(_csv()));
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();
    await pTester.scrollUntilVisible(
      find.byKey(const Key('savings-proposal')),
      300,
      scrollable: find.byType(Scrollable).first,
    );

    await pTester.scrollUntilVisible(
      find.byKey(const Key('savings-reserve')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Reste de chaque mois'), findsOneWidget);
    expect(find.byKey(const Key('savings-reserve')), findsOneWidget);
    await pTester.scrollUntilVisible(
      find.textContaining('Banque de France'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Banque de France'), findsOneWidget);
  });

  testWidgets('copier le récapitulatif trimestriel le met dans le presse-papiers', (pTester) async {
    final vClipboard = MemoryClipboard();
    await _open(pTester, () async => _bytes(_csv()), pClipboard: vClipboard);
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();
    await pTester.scrollUntilVisible(
      find.byKey(const Key('quarterly-copy')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await pTester.tap(find.byKey(const Key('quarterly-copy')));
    await pTester.pump();

    expect(vClipboard.text, contains('Déclaration trimestrielle'));
    expect(vClipboard.text, contains('2\u202f100,00'));
  });

  testWidgets('les relevés rangés dans les dossiers sont lus et analysés à l\'ouverture', (
    pTester,
  ) async {
    final vProofs = MemoryProofStore(next: 'r1.csv');
    final vPapers = PapersController(MemoryPaperStore(), proofs: vProofs, clock: () => fixedNow);
    final vFolder = await vPapers.addFolder('Banque test');
    await vPapers.addPaper(
      vFolder.id,
      PaperKind.bankStatement,
      DateTime(2026, 11),
      pSource: ProofSource.camera,
    );
    await vProofs.put('r1.csv', _bytes(_csv()));
    final vItems = ItemsController(MemoryItemStore([]), clock: () => fixedNow);
    await vItems.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);

    await pTester.pumpWidget(
      localized(StatementsScreen(items: vItems, papers: vPapers, sealIterations: 1000)),
    );
    await pTester.pumpAndSettle();

    expect(find.textContaining('1 relevé rangé lu'), findsOneWidget);
    expect(find.byKey(const Key('tile-income')), findsOneWidget);
  });

  testWidgets('sans relevé rangé, l\'écran le dit au lieu de rester vide', (pTester) async {
    final vPapers = PapersController(
      MemoryPaperStore(),
      proofs: MemoryProofStore(),
      clock: () => fixedNow,
    );
    final vItems = ItemsController(MemoryItemStore([]), clock: () => fixedNow);
    await vItems.load();

    await pTester.pumpWidget(
      localized(StatementsScreen(items: vItems, papers: vPapers, sealIterations: 1000)),
    );
    await pTester.pumpAndSettle();

    expect(find.textContaining('Aucun relevé rangé'), findsOneWidget);
  });

  testWidgets('en vue condensée : indicateurs et roue en tête, détail replié', (pTester) async {
    await _open(pTester, () async => _bytes(_csv()), pCollapse: true);
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('indicator-balance')), findsOneWidget);
    expect(find.byKey(const Key('category-donut')), findsOneWidget);
    expect(find.byKey(const Key('donut-total')), findsOneWidget);
    expect(find.byKey(const Key('donut-row-groceries')), findsOneWidget);
    expect(find.byKey(const Key('statements-detail')), findsOneWidget);
    // Le détail se range en trois paquets repliés, chacun derrière un titre court
    await pTester.tap(find.byKey(const Key('statements-detail')));
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('statements-group-0')), findsOneWidget);
    expect(find.text('Où va l\'argent'), findsOneWidget);
    expect(find.byKey(const Key('statements-group-2')), findsOneWidget);

    await pTester.tap(find.byKey(const Key('donut-period')));
    await pTester.pump();

    expect(find.byKey(const Key('donut-row-groceries')), findsOneWidget);
  });

  testWidgets('un fichier binaire est refusé sans être lu, avec un message', (pTester) async {
    final vBinary = Uint8List.fromList(List.generate(600, (pAt) => pAt % 2 == 0 ? 0 : 1));
    await _open(pTester, () async => vBinary);
    await pTester.tap(find.byKey(const Key('statements-pick')));
    await pTester.pumpAndSettle();

    expect(
      find.text('Ce fichier n\'est ni un PDF ni un CSV : il n\'a pas été lu.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('import-progress')), findsNothing);
  });
}
