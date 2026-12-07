import 'package:flutter/widgets.dart';

import 'app.dart';
import 'platform/app_services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final (vItems, vSettings) = await openAppServices();
  runApp(JalonApp(items: vItems, settings: vSettings));
}
