import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/widgets.dart';

import 'app.dart';
import 'platform/app_services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final (vItems, vSettings, vPapers) = await openAppServices();
  final vCrashLog = await openCrashLog();
  // Un plantage est noté sur le téléphone, sans rien envoyer ; le message de l'erreur n'est pas gardé
  FlutterError.onError = (pDetails) {
    FlutterError.presentError(pDetails);
    vCrashLog.record(pDetails.exception, pDetails.stack ?? StackTrace.empty, DateTime.now());
  };
  PlatformDispatcher.instance.onError = (pError, pStack) {
    vCrashLog.record(pError, pStack, DateTime.now());

    return true;
  };
  // Les familles coupées dans les réglages le sont aussi pour les rappels
  void applyMuted() => vItems.setMutedFamilies(vSettings.mutedFamilies);
  applyMuted();
  vSettings.addListener(applyMuted);
  runApp(JalonApp(items: vItems, settings: vSettings, papers: vPapers, crashLog: vCrashLog));
}
