import '../logic/activity_log.dart';
import '../logic/crash_log.dart';
import '../logic/disk_space.dart';
import '../state/items_controller.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';
import '../storage/browser_stores.dart';
import '../storage/pc_bridge_store.dart';
import '../storage/share_inbox.dart';
import '../storage/weekly_send_store.dart';

/// Web : les données restent dans le navigateur, sur l'appareil, jamais envoyées. Pas de
/// notification programmée, de widget ni de photo : l'export vers l'agenda donne les rappels.
Future<(ItemsController, SettingsController, PapersController)> openAppServices() async {
  final vItems = ItemsController(BrowserItemStore());
  await vItems.load();
  final vSettings = SettingsController(BrowserSettingsStore());
  await vSettings.load();
  vItems.onRemoved = vSettings.noteItemDeleted;

  final vPapers = PapersController(BrowserPaperStore());
  await vPapers.load();

  return (vItems, vSettings, vPapers);
}

/// Web : le journal de l'appli reste en mémoire le temps de la page.
Future<ActivityLog> openActivityLog() async => ActivityLog.current;

/// Web : le journal reste en mémoire le temps de la page.
Future<CrashLog> openCrashLog() async => CrashLog();

/// Web : seulement la synchronisation avec le récepteur qui sert la page (le PC de la maison).
Future<PcBridgeStore?> openPcBridge() async => BrowserPcBridgeStore();

Future<WeeklySendStore?> openWeeklySend() async => null;

/// Web : pas de partage venu d'une autre appli.
Future<ShareInbox?> openShareInbox() async => null;

/// Le navigateur ne dit pas l'espace du disque : pas de mesure.
Future<DiskProbe?> openDiskProbe() async => null;
