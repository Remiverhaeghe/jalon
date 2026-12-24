import 'dart:convert';

import '../logic/activity_log.dart';
import '../logic/diagnostic_files.dart';
import '../logic/exchange.dart';
import '../logic/meters_exchange.dart';
import '../logic/pc_bridge.dart';
import '../logic/recovery_crypto.dart';
import '../logic/weekly_send.dart';
import '../net/pc_link.dart';
import '../storage/pc_bridge_store.dart';
import '../storage/weekly_send_store.dart';
import 'backup_data.dart';
import 'items_controller.dart';
import 'papers_controller.dart';
import 'settings_controller.dart';

/// Ce qu'a donné l'envoi de la semaine.
enum WeeklySendResult { notDue, noBridge, sent, failed }

/// Envoie la sauvegarde chiffrée et le fichier d'échéances au PC quand la semaine est passée.
/// Appelé à l'ouverture de l'appli : sans réseau de la maison ou PC éteint, l'envoi échoue sans
/// bruit et sera retenté à la prochaine ouverture ; la date du dernier envoi ne bouge qu'après
/// un dépôt réussi.
Future<WeeklySendResult> runWeeklySend({
  required WeeklySendStore pStore,
  required PcBridgeStore pBridgeStore,
  required PcLink pLink,
  required ItemsController pItems,
  PapersController? pPapers,
  SettingsController? pSettings,
  DateTime? pNow,
}) async {
  final vNow = pNow ?? pItems.now;
  final vSend = await pStore.load();
  if (!weeklySendDue(vSend, vNow)) {
    return WeeklySendResult.notDue;
  }
  final vBridge = await pBridgeStore.load();
  if (!vBridge.isValid) {
    return WeeklySendResult.noBridge;
  }
  try {
    final vClear = await buildBackupClear(pItems: pItems, pPapers: pPapers, pSettings: pSettings);
    final vSealed = await encryptForRecovery(vClear, vSend.publicKey);
    await pLink.send(
      vBridge,
      bridgeFileName('sauvegarde-hebdo', 'json', vNow),
      utf8.encode(vSealed),
    );
    await pLink.send(
      vBridge,
      bridgeFileName('echeances', 'json', vNow),
      utf8.encode(exportExchange(pItems.allItems, vNow)),
    );
    if (pSettings != null && pSettings.meters.isNotEmpty) {
      await pLink.send(
        vBridge,
        bridgeFileName('compteurs', 'json', vNow),
        utf8.encode(exportMetersExchange(pSettings.meters, vNow)),
      );
    }
    final vDiagnostics = diagnosticTexts(
      pLog: ActivityLog.current,
      pNow: vNow,
      pFacts: ['éléments : ${pItems.allItems.length}'],
    );
    for (final vFile in vDiagnostics.entries) {
      await pLink.send(vBridge, bridgeFileName(vFile.key, 'txt', vNow), utf8.encode(vFile.value));
    }
  } on Object catch (pError) {
    noteActivity(
      'envoi-semaine',
      'Envoi hebdomadaire impossible : ${pError.runtimeType}',
      pLevel: LogLevel.error,
    );

    return WeeklySendResult.failed;
  }
  await pStore.save(vSend.copyWith(lastSent: vNow));
  noteActivity('envoi-semaine', 'Sauvegarde hebdomadaire déposée sur le PC');

  return WeeklySendResult.sent;
}

/// Dépose tout de suite la sauvegarde chiffrée pour la clé de récupération, après un import de
/// papiers : les papiers rangés sont ainsi sur le PC sans attendre la semaine. Rien ne part sans
/// l'envoi hebdomadaire activé (donc sans clé) ni sans PC réglé ; un échec se retente à
/// l'ouverture suivante. Les papiers ne partent jamais en clair.
Future<WeeklySendResult> sendBackupNow({
  required WeeklySendStore pStore,
  required PcBridgeStore pBridgeStore,
  required PcLink pLink,
  required ItemsController pItems,
  PapersController? pPapers,
  SettingsController? pSettings,
  DateTime? pNow,
}) async {
  final vNow = pNow ?? pItems.now;
  final vSend = await pStore.load();
  if (!vSend.isReady) {
    return WeeklySendResult.notDue;
  }
  final vBridge = await pBridgeStore.load();
  if (!vBridge.isValid) {
    return WeeklySendResult.noBridge;
  }
  try {
    final vClear = await buildBackupClear(pItems: pItems, pPapers: pPapers, pSettings: pSettings);
    final vSealed = await encryptForRecovery(vClear, vSend.publicKey);
    await pLink.send(
      vBridge,
      bridgeFileName('sauvegarde-hebdo', 'json', vNow),
      utf8.encode(vSealed),
    );
  } on Object catch (pError) {
    noteActivity(
      'envoi-semaine',
      'Envoi après import impossible : ${pError.runtimeType}',
      pLevel: LogLevel.error,
    );

    return WeeklySendResult.failed;
  }
  await pStore.save(vSend.copyWith(lastSent: vNow));
  noteActivity('envoi-semaine', 'Sauvegarde déposée sur le PC après un import');

  return WeeklySendResult.sent;
}
