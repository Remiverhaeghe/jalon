import 'dart:io';
import 'dart:ui' as ui;

import 'package:path_provider/path_provider.dart';

import '../logic/activity_log.dart';
import '../logic/crash_log.dart';
import '../notify/reminder_scheduler.dart';
import '../state/cap_widget_sync.dart';
import '../state/items_controller.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';
import '../logic/disk_space.dart';
import '../storage/crash_store.dart';
import '../storage/file_disk_probe.dart';
import '../storage/file_item_store.dart';
import '../storage/paper_store.dart';
import '../storage/pc_bridge_store.dart';
import '../storage/weekly_send_store.dart';
import '../storage/proof_store.dart';
import '../storage/settings_store.dart';
import '../storage/share_inbox.dart';
import '../storage/system_biometrics.dart';
import '../storage/widget_store.dart';

/// Téléphone : éléments, réglages, widget et photos dans le dossier de l'appli, rappels en
/// notifications locales.
Future<(ItemsController, SettingsController, PapersController)> openAppServices() async {
  final vFolder = await getApplicationDocumentsDirectory();
  final vScheduler = LocalReminderScheduler(
    textsFor: () => reminderTexts(ui.PlatformDispatcher.instance.locale),
  );
  final vItems = ItemsController(
    FileItemStore(File('${vFolder.path}/jalon.json')),
    widget: FileWidgetStore(File('${vFolder.path}/widget.json')),
    proofs: FileProofStore(Directory('${vFolder.path}/proofs')),
    scheduler: vScheduler,
  );
  await vItems.load();
  vScheduler.onSnooze = (pId, pDays) async {
    await vItems.snoozeById(pId, pDays);
  };
  await vScheduler.handleLaunch().catchError((Object _) {});
  final vSettings = SettingsController(
    FileSettingsStore(File('${vFolder.path}/settings.json')),
    biometrics: SystemBiometrics(),
  );
  await vSettings.load();
  vItems.onRemoved = vSettings.noteItemDeleted;
  syncCapWidget(vSettings, FileWidgetStore(File('${vFolder.path}/cap.json')));

  final vPapers = PapersController(
    FilePaperStore(File('${vFolder.path}/papiers.json')),
    proofs: FileProofStore(Directory('${vFolder.path}/papiers-photos')),
  );
  await vPapers.load();

  return (vItems, vSettings, vPapers);
}

/// Journal de l'appli (`journal.txt`), dans le dossier de l'appli ; il devient le journal courant.
Future<ActivityLog> openActivityLog() async {
  final vFolder = await getApplicationDocumentsDirectory();
  final vLog = ActivityLog(store: FileCrashStore(File('${vFolder.path}/journal.txt')));
  await vLog.load();
  ActivityLog.current = vLog;

  return vLog;
}

/// Journal local des plantages, dans le dossier de l'appli.
Future<CrashLog> openCrashLog() async {
  final vFolder = await getApplicationDocumentsDirectory();
  final vLog = CrashLog(store: FileCrashStore(File('${vFolder.path}/plantages.txt')));
  await vLog.load();

  return vLog;
}

/// Réglage du dépôt sur le PC de la maison (`pont-pc.json`, hors sauvegarde : il porte le jeton).
Future<PcBridgeStore?> openPcBridge() async {
  final vFolder = await getApplicationDocumentsDirectory();

  return FilePcBridgeStore(File('${vFolder.path}/pont-pc.json'));
}

/// Réglage de l'envoi hebdomadaire (`envoi-semaine.json`, clé publique seulement, hors sauvegarde).
Future<WeeklySendStore?> openWeeklySend() async {
  final vFolder = await getApplicationDocumentsDirectory();

  return FileWeeklySendStore(File('${vFolder.path}/envoi-semaine.json'));
}

/// Boîte des partages venus d'une autre appli (`partage/`, remplie par `ShareActivity`).
Future<ShareInbox?> openShareInbox() async {
  final vFolder = await getApplicationDocumentsDirectory();

  return FileShareInbox(Directory('${vFolder.path}/partage'));
}

/// La mesure de l'espace pris par l'appli et de l'espace libre du disque.
Future<DiskProbe?> openDiskProbe() async {
  final vFolder = await getApplicationDocumentsDirectory();

  return FileDiskProbe(vFolder);
}
