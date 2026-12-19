import 'dart:convert';

import '../logic/activity_log.dart';
import '../logic/backup.dart';
import '../logic/secret_box.dart';
import '../logic/sync_extras.dart';
import '../logic/sync_merge.dart';
import '../storage/paper_store.dart';
import '../net/pc_link.dart';
import '../net/sync_link.dart';
import '../storage/pc_bridge_store.dart';
import 'backup_data.dart';
import '../logic/backup_proofs.dart';
import 'items_controller.dart';
import 'papers_controller.dart';
import 'settings_controller.dart';

enum SyncStatus { done, noBridge, wrongPassphrase, failed }

/// Ce qu'a donné une synchronisation : l'état, ce qui est venu de l'autre côté, la raison d'un échec.
class SyncOutcome {
  const SyncOutcome(
    this.status, {
    this.added = 0,
    this.updated = 0,
    this.removed = 0,
    this.extras = 0,
    this.photos = 0,
    this.reason,
  });

  final SyncStatus status;
  final int added;
  final int updated;
  final int removed;

  /// Papiers et réglages venus de l'autre côté.
  final int extras;

  /// Photos et pièces venues de l'autre côté.
  final int photos;
  final String? reason;
}

/// Récupère la version chiffrée gardée par le PC, la fusionne avec les éléments d'ici (le plus
/// récent gagne), puis y dépose le résultat chiffré. Le mot de passe ne sort jamais du téléphone.
Future<SyncOutcome> runSync({
  required SyncLink pLink,
  required PcBridgeStore pBridgeStore,
  required ItemsController pItems,
  SettingsController? pSettings,
  PapersController? pPapers,
  required String pPassphrase,
  int pIterations = defaultIterations,
}) async {
  final vBridge = await pBridgeStore.load();
  if (!vBridge.isValid) {
    return const SyncOutcome(SyncStatus.noBridge);
  }
  try {
    final vRemoteSealed = await pLink.fetch(vBridge);
    var rAdded = 0;
    var rUpdated = 0;
    var rRemoved = 0;
    var rExtras = 0;
    var rPhotos = 0;
    var vDeleted = pSettings?.deletedItems ?? const <String, DateTime>{};
    if (vRemoteSealed != null) {
      final vClear = await openText(vRemoteSealed, pPassphrase);
      final vRemote = vClear == null ? null : importBackup(vClear);
      if (vRemote == null) {
        noteActivity('synchro', 'mot de passe refusé ou fichier abîmé');

        return const SyncOutcome(SyncStatus.wrongPassphrase);
      }
      final vMerged = mergeItems(
        pItems.allItems,
        vRemote,
        pLocalDeleted: vDeleted,
        pRemoteDeleted: deletedFromJson((jsonDecode(vClear!) as Map)['deleted']),
      );
      vDeleted = vMerged.deleted;
      rRemoved = vMerged.removed;
      rAdded = vMerged.added;
      rUpdated = vMerged.updated;
      if (vMerged.changedLocal) {
        await pItems.replaceAll(vMerged.items);
      }
      final vRemoteMap = jsonDecode(vClear) as Map<String, Object?>;
      if (pPapers != null && vRemoteMap['papers'] != null) {
        final vPapersMerge = mergePapers(pPapers.data, PaperData.fromJson(vRemoteMap['papers']));
        if (vPapersMerge.added + vPapersMerge.updated > 0) {
          await pPapers.replaceAll(vPapersMerge.data);
          rExtras += vPapersMerge.added + vPapersMerge.updated;
        }
      }
      rPhotos +=
          await putMissingProofs(pItems.proofs, decodeProofs(vRemoteMap['proofs'])) +
          await putMissingProofs(pPapers?.proofs, decodeProofs(vRemoteMap['paperProofs']));
      final vRemoteSettings = vRemoteMap['settings'];
      if (pSettings != null && vRemoteSettings is Map<String, Object?>) {
        final vSettingsMerge = mergeSettings(
          pSettings.backupData,
          vRemoteSettings,
          pSkip: const {'deletedItems'},
        );
        if (vSettingsMerge.added > 0) {
          await pSettings.restoreBackupData(vSettingsMerge.data);
          rExtras += vSettingsMerge.added;
        }
      }
    }
    await pSettings?.setDeletedItems(vDeleted, pItems.now);
    final vSealed = await sealText(
      await _payload(pItems, vDeleted, pPapers, pSettings),
      pPassphrase,
      pIterations: pIterations,
    );
    await pLink.store(vBridge, vSealed);
    noteActivity(
      'synchro',
      'fusion faite : $rAdded ajouté(s), $rUpdated mis à jour, $rRemoved retiré(s)',
    );

    return SyncOutcome(
      SyncStatus.done,
      added: rAdded,
      updated: rUpdated,
      removed: rRemoved,
      extras: rExtras,
      photos: rPhotos,
    );
  } on PcLinkException catch (pError) {
    return SyncOutcome(SyncStatus.failed, reason: pError.reason);
  }
}

/// Les éléments au format de la sauvegarde, plus les suppressions notées.
Future<String> _payload(
  ItemsController pItems,
  Map<String, DateTime> pDeleted,
  PapersController? pPapers,
  SettingsController? pSettings,
) async {
  final vBackup = jsonDecode(exportBackup(pItems.allItems, pItems.now)) as Map<String, Object?>;
  if (pDeleted.isNotEmpty) {
    vBackup['deleted'] = deletedToJson(pDeleted);
  }
  if (pPapers != null) {
    vBackup['papers'] = pPapers.data.toJson();
  }
  if (pSettings != null && pSettings.backupData.isNotEmpty) {
    vBackup['settings'] = pSettings.backupData;
  }

  final vProofs = await readAllProofs(pItems, pPapers, pSettings);
  if (vProofs.items.isNotEmpty) {
    vBackup['proofs'] = encodeProofs(vProofs.items);
  }
  if (vProofs.papers.isNotEmpty) {
    vBackup['paperProofs'] = encodeProofs(vProofs.papers);
  }

  return jsonEncode(vBackup);
}
