import 'dart:convert';
import 'dart:typed_data';

import '../logic/backup.dart';
import '../logic/backup_proofs.dart';
import '../logic/incidents.dart';
import '../logic/papers.dart';
import '../logic/rental.dart';
import '../storage/proof_store.dart';
import 'items_controller.dart';
import 'papers_controller.dart';
import 'settings_controller.dart';

/// Contenu d'une sauvegarde complète en clair : éléments, papiers, réglages et pièces jointes.
/// Les appelants le chiffrent (mot de passe ou clé de récupération) avant tout envoi.
Future<String> buildBackupClear({
  required ItemsController pItems,
  PapersController? pPapers,
  SettingsController? pSettings,
}) async {
  final vProofs = await readAllProofs(pItems, pPapers, pSettings);

  return jsonEncode({
    'items': exportBackup(pItems.allItems, pItems.now),
    if (pPapers != null) 'papers': pPapers.data.toJson(),
    if (pSettings != null)
      if (pSettings.backupData.isNotEmpty) 'settings': pSettings.backupData,
    if (vProofs.items.isNotEmpty) 'proofs': encodeProofs(vProofs.items),
    if (vProofs.papers.isNotEmpty) 'paperProofs': encodeProofs(vProofs.papers),
  });
}

/// Pièces jointes lues dans les rangements : celles des éléments et celles des papiers.
typedef ProofSets = ({Map<String, Uint8List> items, Map<String, Uint8List> papers});

/// Lit toutes les pièces citées par les éléments, les logements loués, les sinistres et les
/// papiers.
Future<ProofSets> readAllProofs(
  ItemsController pItems,
  PapersController? pPapers,
  SettingsController? pSettings,
) async {
  final vItemProofs = await _readProofs(pItems.proofs, [
    for (final vItem in pItems.allItems) vItem.proof,
    // Factures jointes aux dépenses des logements loués, rangées avec celles des éléments
    for (final vExpense in pSettings?.rental.expenses ?? const <RentalExpense>[]) vExpense.proof,
    // Photos des sinistres
    for (final vIncident in pSettings?.incidents ?? const <Incident>[]) ...vIncident.photos,
  ]);
  final vPaperProofs = await _readProofs(pPapers?.proofs, [
    for (final vPaper in pPapers?.data.papers ?? const <Paper>[]) vPaper.proof,
  ]);

  return (items: vItemProofs, papers: vPaperProofs);
}

/// Range dans [pStore] les pièces de [pProofs] qui n'y sont pas ; rend leur nombre.
Future<int> putMissingProofs(ProofStore? pStore, Map<String, Uint8List> pProofs) async {
  if (pStore == null) {
    return 0;
  }
  var rAdded = 0;
  for (final vEntry in pProofs.entries) {
    if (await pStore.read(vEntry.key) == null) {
      await pStore.put(vEntry.key, vEntry.value);
      rAdded++;
    }
  }

  return rAdded;
}

/// Contenu des pièces [pNames] qui existent encore dans [pStore].
Future<Map<String, Uint8List>> _readProofs(ProofStore? pStore, List<String?> pNames) async {
  final rProofs = <String, Uint8List>{};
  for (final vName in pNames.whereType<String>()) {
    final vBytes = await pStore?.read(vName);
    if (vBytes != null) {
      rProofs[vName] = vBytes;
    }
  }

  return rProofs;
}
