import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/widgets.dart';

import 'app.dart';
import 'logic/activity_log.dart';
import 'logic/late_papers.dart';
import 'logic/disk_space.dart';
import 'logic/rights_watch.dart';
import 'state/job_store.dart';
import 'logic/rental_payments.dart';
import 'logic/app_version.dart';
import 'logic/fire_and_log.dart';
import 'logic/follow_up_reminders.dart';
import 'logic/paper_reminders.dart';
import 'logic/pending.dart';
import 'net/pc_link.dart';
import 'platform/app_services.dart';
import 'ui/trace_observer.dart';
import 'state/big_payment_store.dart';
import 'state/budget_alert_refresh.dart';
import 'state/weekly_send_runner.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Le journal s'ouvre d'abord : la première programmation des rappels y est notée
  await openActivityLog();
  noteActivity(
    'demarrage',
    ActivityLog.current.endedCleanly
        ? 'Démarrage de Jalon $appVersionFull'
        : 'Démarrage après un arrêt non propre : l\'appli a été coupée sans passer en arrière-plan',
    pLevel: ActivityLog.current.endedCleanly ? LogLevel.info : LogLevel.warning,
  );
  noteActivity('ecrans', 'Appli : resumed');
  final (vItems, vSettings, vPapers) = await openAppServices();
  DiskProbe.current = await openDiskProbe();
  final vCrashLog = await openCrashLog();
  final vPcBridge = await openPcBridge();
  final vWeekly = await openWeeklySend();
  final vShareInbox = await openShareInbox();
  // Un plantage est noté sur le téléphone, sans rien envoyer ; le message de l'erreur n'est pas gardé
  FlutterError.onError = (pDetails) {
    FlutterError.presentError(pDetails);
    vCrashLog.record(pDetails.exception, pDetails.stack ?? StackTrace.empty, DateTime.now());
    noteActivity(
      'erreurs',
      'Erreur de l\'appli : ${pDetails.exception.runtimeType}',
      pLevel: LogLevel.error,
    );
  };
  PlatformDispatcher.instance.onError = (pError, pStack) {
    vCrashLog.record(pError, pStack, DateTime.now());
    noteActivity('erreurs', 'Erreur non rattrapée : ${pError.runtimeType}', pLevel: LogLevel.error);

    return true;
  };
  WidgetsBinding.instance.addObserver(LifecycleTrace());
  // Les familles coupées dans les réglages le sont aussi pour les rappels
  void applyMuted() {
    vItems.setMutedFamilies(vSettings.mutedFamilies);
    vItems.setPausedUntil(vSettings.pausedUntil);
    vItems.setReminderHour(vSettings.reminderHour);
    vItems.setFamilyHours(vSettings.familyHours);
    vItems.setBigPaymentCents(vSettings.bigPaymentCents);
  }

  applyMuted();
  vSettings.addListener(applyMuted);
  // Une démarche sans réponse prévient le jour où elle atteint le délai choisi
  void applyFollowUps() => vItems.setFollowUps(
    vSettings.followUpNotify
        ? followUpReminders(
            pendingTodos(vPapers.data, DateTime.now()),
            DateTime.now(),
            pAfterDays: vSettings.followUpDays,
          )
        : const [],
  );
  applyFollowUps();
  vSettings.addListener(applyFollowUps);
  vPapers.addListener(applyFollowUps);
  // Pièces d'identité et démarches datées, rappelées avec le nom de la personne
  void applyPaperReminders() => vItems.setPaperReminders([
    ...paperReminders(
      pFolders: vPapers.data.folders,
      pIdentities: vPapers.data.identities,
      pTodos: vPapers.data.todos,
      pNow: DateTime.now(),
    ),
    ...rightStepReminders(vSettings.jobOf(''), DateTime.now()),
  ]);
  applyPaperReminders();
  vPapers.addListener(applyPaperReminders);
  vSettings.addListener(applyPaperReminders);
  // Le résumé du dimanche cite aussi les loyers en retard et les papiers attendus
  void applySummaryAlerts() {
    final vNow = DateTime.now();
    final vRental = vSettings.rental;
    vItems.setSummaryAlerts(
      lateRents: [
        for (final vLease in vRental.leases) ...lateMonths(vLease, vRental.payments, vNow),
      ].length,
      latePapers: latePapers(vPapers.data, vNow).length,
    );
  }

  applySummaryAlerts();
  vSettings.addListener(applySummaryAlerts);
  vPapers.addListener(applySummaryAlerts);
  // Une fois par semaine, la sauvegarde chiffrée part sur le PC de la maison si l'envoi est actif
  if (vWeekly != null && vPcBridge != null) {
    fireAndLog(
      'envoi de la semaine',
      runWeeklySend(
        pStore: vWeekly,
        pBridgeStore: vPcBridge,
        pLink: const HttpPcLink(),
        pItems: vItems,
        pPapers: vPapers,
        pSettings: vSettings,
        pNow: DateTime.now(),
      ),
    );
  }
  // Les plafonds de budget de l'accueil se recalculent à l'ouverture, sans passer par les Relevés
  fireAndLog(
    'alertes de budget au lancement',
    refreshBudgetAlerts(pPapers: vPapers, pSettings: vSettings),
  );
  runApp(
    JalonApp(
      items: vItems,
      settings: vSettings,
      papers: vPapers,
      crashLog: vCrashLog,
      pcBridge: vPcBridge,
      weeklySend: vWeekly,
      shareInbox: vShareInbox,
      askName: true,
    ),
  );
}
