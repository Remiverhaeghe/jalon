import 'dart:convert';

import '../logic/activity_log.dart';
import '../logic/backup.dart';
import '../logic/secret_box.dart';
import '../logic/sync_merge.dart';
import '../net/pc_link.dart';
import '../net/sync_link.dart';
import '../storage/pc_bridge_store.dart';
import 'items_controller.dart';
import 'settings_controller.dart';

enum SyncStatus { done, noBridge, wrongPassphrase, failed }

/// Ce qu'a donné une synchronisation : l'état, ce qui est venu de l'autre côté, la raison d'un échec.
class SyncOutcome {
  const SyncOutcome(this.status, {this.added = 0, this.updated = 0, this.removed = 0, this.reason});

  final SyncStatus status;
  final int added;
  final int updated;
  final int removed;
  final String? reason;
}

/// Récupère la version chiffrée gardée par le PC, la fusionne avec les éléments d'ici (le plus
/// récent gagne), puis y dépose le résultat chiffré. Le mot de passe ne sort jamais du téléphone.
Future<SyncOutcome> runSync({
  required SyncLink pLink,
  required PcBridgeStore pBridgeStore,
  required ItemsController pItems,
  SettingsController? pSettings,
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
    }
    await pSettings?.setDeletedItems(vDeleted, pItems.now);
    final vSealed = await sealText(
      _payload(pItems, vDeleted),
      pPassphrase,
      pIterations: pIterations,
    );
    await pLink.store(vBridge, vSealed);
    noteActivity(
      'synchro',
      'fusion faite : $rAdded ajouté(s), $rUpdated mis à jour, $rRemoved retiré(s)',
    );

    return SyncOutcome(SyncStatus.done, added: rAdded, updated: rUpdated, removed: rRemoved);
  } on PcLinkException catch (pError) {
    return SyncOutcome(SyncStatus.failed, reason: pError.reason);
  }
}

/// Les éléments au format de la sauvegarde, plus les suppressions notées.
String _payload(ItemsController pItems, Map<String, DateTime> pDeleted) {
  final vBackup = jsonDecode(exportBackup(pItems.allItems, pItems.now)) as Map<String, Object?>;
  if (pDeleted.isNotEmpty) {
    vBackup['deleted'] = deletedToJson(pDeleted);
  }

  return jsonEncode(vBackup);
}
