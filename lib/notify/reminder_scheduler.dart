import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../l10n/gen/app_localizations.dart';
import '../logic/agenda.dart';
import '../logic/follow_up_reminders.dart';
import '../logic/paper_reminders.dart';
import '../ui/paper_text.dart' show identityKindText;
import '../logic/reminders.dart';
import '../logic/sunday_summary.dart';

/// Textes de l'appli dans la langue du téléphone, le français quand elle n'est pas gérée.
AppLocalizations reminderTexts(Locale pLocale) {
  final vKnown = AppLocalizations.supportedLocales.any(
    (pItem) => pItem.languageCode == pLocale.languageCode,
  );

  return lookupAppLocalizations(vKnown ? pLocale : const Locale('fr'));
}

/// Phrase d'un rappel : « Renouvellement dans 3 jours ».
String reminderBody(AppLocalizations pTexts, PlannedReminder pReminder) {
  final vWhen = pTexts.whenDays(pReminder.days);

  return switch (pReminder.event.kind) {
    DueKind.renewal => pTexts.reminderRenewal(vWhen),
    DueKind.notice => pTexts.reminderNotice(vWhen),
    DueKind.maintenance => pTexts.reminderMaintenance(vWhen),
    DueKind.expiry => pTexts.reminderExpiry(vWhen),
    DueKind.endOfLife => pTexts.reminderEndOfLife(vWhen),
    DueKind.promoEnd => pTexts.reminderPromoEnd(vWhen),
    DueKind.mileage => pTexts.reminderMileage(vWhen),
  };
}

/// Texte d'une notification récapitulative : une ligne par échéance, « Nom : Renouvellement
/// dans 3 jours ».
String digestBody(AppLocalizations pTexts, ReminderGroup pGroup) => [
  for (final vReminder in pGroup.reminders)
    '${vReminder.event.item.name} : ${reminderBody(pTexts, vReminder)}',
].join('\n');

/// Titre d'un rappel de papier, marqué du nom de la personne : « Marie · Passeport ».
String paperReminderTitle(AppLocalizations pTexts, PaperReminder pReminder) {
  if (pReminder.kind == PaperReminderKind.rightStep) {
    return pTexts.rightStepTitle(pReminder.years);
  }
  final vWhat = switch (pReminder.kind) {
    PaperReminderKind.identityExpiry => identityKindText(pTexts, pReminder.identity!),
    PaperReminderKind.todoDue => pReminder.title,
    PaperReminderKind.rightStep => '',
  };

  return pTexts.paperReminderTitle(pReminder.person, vWhat);
}

/// Phrase d'un rappel de papier : « Expire dans 90 jours : prépare le renouvellement ».
String paperReminderBody(AppLocalizations pTexts, PaperReminder pReminder) =>
    switch (pReminder.kind) {
      PaperReminderKind.identityExpiry => pTexts.identityReminderBody(pReminder.days),
      PaperReminderKind.todoDue => pTexts.todoReminderBody(pReminder.days),
      PaperReminderKind.rightStep => pTexts.rightStepBody(pReminder.days),
    };

/// Programme les rappels sur le téléphone ; remplacé par un faux dans les tests.
abstract interface class ReminderScheduler {
  /// Demande l'accord d'afficher des notifications (Android 13 et plus).
  Future<void> requestPermission();

  /// Remplace tous les rappels programmés par [pReminders] et par les relances [pFollowUps].
  Future<void> replaceAll(
    List<PlannedReminder> pReminders, {
    List<FollowUpReminder> pFollowUps = const [],
    List<PaperReminder> pPapers = const [],
    List<SundaySummary> pSummaries = const [],
  });
}

/// Notifications Android programmées à l'heure du rappel, sans réseau. Android les efface au
/// redémarrage : l'appli les reprogramme à chaque ouverture.
class LocalReminderScheduler implements ReminderScheduler {
  LocalReminderScheduler({required this.textsFor}) : _plugin = FlutterLocalNotificationsPlugin();

  /// Donne les textes à utiliser, pour suivre la langue du téléphone.
  final AppLocalizations Function() textsFor;

  /// Reporte les rappels de l'élément d'un jour ; branché par l'appli sur ses éléments.
  Future<void> Function(String pItemId, int pDays)? onSnooze;

  final FlutterLocalNotificationsPlugin _plugin;
  var _ready = false;

  /// Identifiant de l'action « Reporter d'un jour » d'une notification.
  static const snoozeDayActionId = 'snooze1';
  static const snoozeWeekActionId = 'snooze7';

  /// Nombre de jours de report que demande l'action [pActionId] ; null pour toute autre action.
  static int? snoozeDaysOf(String? pActionId) => switch (pActionId) {
    snoozeDayActionId => 1,
    snoozeWeekActionId => 7,
    _ => null,
  };

  void _answer(NotificationResponse pResponse) {
    final vItem = pResponse.payload;
    final vDays = snoozeDaysOf(pResponse.actionId);
    if (vDays != null && vItem != null && vItem.isNotEmpty) {
      onSnooze?.call(vItem, vDays);
    }
  }

  /// Applique l'action de la notification qui a ouvert l'appli (appli fermée au moment du geste).
  Future<void> handleLaunch() async {
    await _init();
    final vDetails = await _plugin.getNotificationAppLaunchDetails();
    final vResponse = vDetails?.notificationResponse;
    if (vDetails != null && vDetails.didNotificationLaunchApp && vResponse != null) {
      _answer(vResponse);
    }
  }

  Future<void> _init() async {
    if (_ready) {
      return;
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: _answer,
    );
    _ready = true;
  }

  @override
  Future<void> requestPermission() async {
    await _init();
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  @override
  Future<void> replaceAll(
    List<PlannedReminder> pReminders, {
    List<FollowUpReminder> pFollowUps = const [],
    List<PaperReminder> pPapers = const [],
    List<SundaySummary> pSummaries = const [],
  }) async {
    await _init();
    await _plugin.cancelAll();
    final vTexts = textsFor();
    var vId = 0;
    for (final vGroup in groupReminders(pReminders)) {
      if (vGroup.isDigest) {
        await _show(
          vId++,
          vGroup.at,
          vTexts.reminderDigestTitle(vGroup.reminders.length),
          digestBody(vTexts, vGroup),
        );
      } else {
        for (final vReminder in vGroup.reminders) {
          await _show(
            vId++,
            vReminder.at,
            vReminder.event.item.name,
            reminderBody(vTexts, vReminder),
            pSnooze: (
              vReminder.event.item.id,
              vTexts.reminderSnoozeAction,
              vTexts.reminderSnoozeWeekAction,
            ),
          );
        }
      }
    }
    for (final vFollow in pFollowUps) {
      await _show(vId++, vFollow.at, vFollow.title, vTexts.followUpReminderBody(vFollow.days));
    }
    for (final vPaper in pPapers) {
      await _show(
        vId++,
        vPaper.at,
        paperReminderTitle(vTexts, vPaper),
        paperReminderBody(vTexts, vPaper),
      );
    }
    for (final vSummary in pSummaries) {
      await _show(vId++, vSummary.at, vTexts.sundaySummaryTitle, summaryBody(vTexts, vSummary));
    }
  }

  /// Phrase du résumé du dimanche : le nombre d'échéances et la première.
  static String summaryBody(AppLocalizations pTexts, SundaySummary pSummary) => [
    if (pSummary.first case final DueEvent vFirst when pSummary.count > 0)
      pTexts.sundaySummaryBody(
        pSummary.count,
        vFirst.item.name,
        pTexts.whenDays(pSummary.firstDays ?? 0),
      ),
    if (pSummary.lateRents > 0) pTexts.sundaySummaryLateRents(pSummary.lateRents),
    if (pSummary.latePapers > 0) pTexts.sundaySummaryLatePapers(pSummary.latePapers),
  ].join(' ');

  Future<void> _show(
    int pId,
    DateTime pAt,
    String pTitle,
    String pBody, {
    (String, String, String)? pSnooze,
  }) {
    final vUtc = pAt.toUtc();

    return _plugin.zonedSchedule(
      id: pId,
      title: pTitle,
      body: pBody,
      payload: pSnooze?.$1,
      scheduledDate: tz.TZDateTime.utc(vUtc.year, vUtc.month, vUtc.day, vUtc.hour, vUtc.minute),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'echeances',
          'Échéances',
          channelDescription: 'Rappels avant un renouvellement, un préavis ou un entretien',
          importance: Importance.high,
          priority: Priority.high,
          styleInformation: BigTextStyleInformation(pBody),
          actions: [
            if (pSnooze != null) ...[
              AndroidNotificationAction(snoozeDayActionId, pSnooze.$2, showsUserInterface: true),
              AndroidNotificationAction(snoozeWeekActionId, pSnooze.$3, showsUserInterface: true),
            ],
          ],
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }
}
