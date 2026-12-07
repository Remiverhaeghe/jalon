import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'notify/reminder_scheduler.dart';
import 'state/items_controller.dart';
import 'state/settings_controller.dart';
import 'storage/file_item_store.dart';
import 'storage/proof_store.dart';
import 'storage/settings_store.dart';
import 'storage/widget_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final vFolder = await getApplicationDocumentsDirectory();
  final vItems = ItemsController(
    FileItemStore(File('${vFolder.path}/jalon.json')),
    widget: FileWidgetStore(File('${vFolder.path}/widget.json')),
    proofs: FileProofStore(Directory('${vFolder.path}/proofs')),
    scheduler: LocalReminderScheduler(
      textsFor: () => reminderTexts(ui.PlatformDispatcher.instance.locale),
    ),
  );
  await vItems.load();
  final vSettings = SettingsController(FileSettingsStore(File('${vFolder.path}/settings.json')));
  await vSettings.load();
  runApp(JalonApp(items: vItems, settings: vSettings));
}
