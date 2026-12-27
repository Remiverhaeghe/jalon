import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/statement_categories.dart';
import 'package:jalon/state/budget_alert_refresh.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/storage/settings_store.dart';

import '../support/fakes.dart';

const _csv =
    'Date;Libellé;Montant\n05/12/2026;CARREFOUR MARKET;-85,00\n09/12/2026;CARREFOUR CITY;-20,00\n';

void main() {
  late MemoryProofStore vProofs;
  late PapersController vPapers;
  late SettingsController vSettings;

  setUp(() async {
    vProofs = MemoryProofStore();
    vPapers = PapersController(MemoryPaperStore(), proofs: vProofs, clock: () => fixedNow);
    await vPapers.load();
    vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
  });

  Future<void> shelve(String pName, Uint8List pBytes, {DateTime? pPeriod}) async {
    await vProofs.put(pName, pBytes);
    final vFolder = vPapers.folders.isEmpty
        ? await vPapers.addFolder('Banque')
        : vPapers.folders.first;
    await vPapers.addPapers([
      Paper(
        id: 'p-$pName',
        folderId: vFolder.id,
        kind: PaperKind.bankStatement,
        period: pPeriod ?? DateTime(2026, 12),
        proof: pName,
      ),
    ]);
  }

  test('le cap du mois est rangé dans les réglages', () async {
    await shelve('a.csv', Uint8List.fromList(utf8.encode(_csv)));

    await refreshBudgetAlerts(pPapers: vPapers, pSettings: vSettings, pNow: DateTime(2026, 12, 10));

    expect(vSettings.rawSetting('monthCap'), isA<Map<String, Object?>>());
  });

  test('sans plafond réglé ni montant inhabituel, aucune alerte', () async {
    await shelve('a.csv', Uint8List.fromList(utf8.encode(_csv)));

    await refreshBudgetAlerts(pPapers: vPapers, pSettings: vSettings, pNow: DateTime(2026, 12, 10));

    expect(vSettings.budgetAlerts.alerts, isEmpty);
    expect(vSettings.budgetAlerts.isEmpty, isTrue);
  });

  test('un montant hors de l\'ordinaire est repéré même sans plafond', () async {
    const vCsv =
        'Date;Libellé;Montant\n05/09/2026;PRLV Garage Test;-40,00\n05/10/2026;PRLV Garage Test;-40,00\n05/11/2026;PRLV Garage Test;-40,00\n05/12/2026;PRLV Garage Test;-400,00\n';
    await shelve('c.csv', Uint8List.fromList(utf8.encode(vCsv)));

    await refreshBudgetAlerts(pPapers: vPapers, pSettings: vSettings, pNow: DateTime(2026, 12, 10));

    expect(vSettings.budgetAlerts.watch.single.cents, 40000);
  });

  test('un plafond presque atteint dans le relevé rangé devient une alerte', () async {
    await vSettings.setStatementBudget(StatementCategory.groceries, 12000);
    await shelve('a.csv', Uint8List.fromList(utf8.encode(_csv)));

    await refreshBudgetAlerts(pPapers: vPapers, pSettings: vSettings);

    final vAlerts = vSettings.budgetAlerts;
    expect(vAlerts.month, DateTime(2026, 12));
    expect(vAlerts.alerts.single.category, StatementCategory.groceries);
    expect(vAlerts.alerts.single.spentCents, 10500);
  });

  test('un relevé illisible ou vide est écarté sans rien changer', () async {
    await vSettings.setStatementBudget(StatementCategory.groceries, 12000);
    await shelve('b.csv', Uint8List.fromList(utf8.encode('rien de lisible')));

    await refreshBudgetAlerts(pPapers: vPapers, pSettings: vSettings);

    expect(vSettings.budgetAlerts.month, isNull);
  });
}
