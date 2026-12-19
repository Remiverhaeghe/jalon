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

  return jsonEncode({
    'items': exportBackup(pItems.allItems, pItems.now),
    if (pPapers != null) 'papers': pPapers.data.toJson(),
    if (pSettings != null)
      if (pSettings.backupData.isNotEmpty) 'settings': pSettings.backupData,
    if (vItemProofs.isNotEmpty) 'proofs': encodeProofs(vItemProofs),
    if (vPaperProofs.isNotEmpty) 'paperProofs': encodeProofs(vPaperProofs),
  });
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
