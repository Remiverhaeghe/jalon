import '../state/items_controller.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';
import '../storage/browser_stores.dart';

/// Web : les données restent dans le navigateur, sur l'appareil, jamais envoyées. Pas de
/// notification programmée, de widget ni de photo : l'export vers l'agenda donne les rappels.
Future<(ItemsController, SettingsController, PapersController)> openAppServices() async {
  final vItems = ItemsController(BrowserItemStore());
  await vItems.load();
  final vSettings = SettingsController(BrowserSettingsStore());
  await vSettings.load();

  final vPapers = PapersController(BrowserPaperStore());
  await vPapers.load();

  return (vItems, vSettings, vPapers);
}
