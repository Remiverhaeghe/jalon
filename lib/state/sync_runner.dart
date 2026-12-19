import '../logic/activity_log.dart';
import '../logic/backup.dart';
import '../logic/pc_bridge.dart';
import '../logic/secret_box.dart';
import '../logic/sync_merge.dart';
import '../net/pc_link.dart';
import '../net/sync_link.dart';
import '../storage/pc_bridge_store.dart';
import 'items_controller.dart';

enum SyncStatus { done, noBridge, wrongPassphrase, failed }

/// Ce qu'a donné une synchronisation : l'état, ce qui est venu de l'autre côté, la raison d'un échec.
class SyncOutcome {
  const SyncOutcome(this.status, {this.added = 0, this.updated = 0, this.reason});

  final SyncStatus status;
  final int added;
  final int updated;
  final String? reason;
}

/// Récupère la version chiffrée gardée par le PC, la fusionne avec les éléments d'ici (le plus
/// récent gagne), puis y dépose le résultat chiffré. Le mot de passe ne sort jamais du téléphone.
Future<SyncOutcome> runSync({
  required SyncLink pLink,
  required PcBridgeStore pBridgeStore,
  required ItemsController pItems,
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
    if (vRemoteSealed != null) {
      final vClear = await openText(vRemoteSealed, pPassphrase);
      final vRemote = vClear == null ? null : importBackup(vClear);
      if (vRemote == null) {
        noteActivity('synchro', 'mot de passe refusé ou fichier abîmé');

        return const SyncOutcome(SyncStatus.wrongPassphrase);
      }
      final vMerged = mergeItems(pItems.allItems, vRemote);
      rAdded = vMerged.added;
      rUpdated = vMerged.updated;
      if (vMerged.changedLocal) {
        await pItems.replaceAll(vMerged.items);
      }
    }
    final vSealed = await sealText(
      exportBackup(pItems.allItems, pItems.now),
      pPassphrase,
      pIterations: pIterations,
    );
    await pLink.store(vBridge, vSealed);
    noteActivity('synchro', 'fusion faite : $rAdded ajouté(s), $rUpdated mis à jour');

    return SyncOutcome(SyncStatus.done, added: rAdded, updated: rUpdated);
  } on PcLinkException catch (pError) {
    return SyncOutcome(SyncStatus.failed, reason: pError.reason);
  }
}
