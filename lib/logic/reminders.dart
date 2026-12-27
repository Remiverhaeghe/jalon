import 'agenda.dart';
import 'due.dart';

/// Délai du rappel ajouté avant un gros paiement : trois jours.
const bigPaymentDays = 3;

/// Un rappel à envoyer à une heure précise.
class PlannedReminder {
  const PlannedReminder({required this.at, required this.event, required this.days});

  /// Moment de la notification, heure locale.
  final DateTime at;

  /// Échéance dont on prévient.
  final DueEvent event;

  /// Nombre de jours restants avant l'échéance à ce moment-là.
  final int days;
}

/// Rappels à poser pour les échéances de [pEvents] : un par délai choisi sur l'élément, à
/// [pHour] heures (ou l'heure propre à l'élément, sinon celle de sa famille dans [pFamilyHours]), ceux déjà passés écartés. Les plus proches d'abord, [pMax] au plus : Android
/// limite le nombre d'alarmes qu'une appli peut programmer.
List<PlannedReminder> plannedReminders(
  Iterable<DueEvent> pEvents,
  DateTime pNow, {
  int pHour = 9,
  Map<DueFamily, int> pFamilyHours = const {},
  int pMax = 60,
  int pBigCents = 0,
}) {
  final rList = <PlannedReminder>[];
  for (final vEvent in pEvents) {
    // L'échéance au kilomètre n'a pas de date : pas de rappel programmé
    if (vEvent.kind == DueKind.mileage) {
      continue;
    }
    // Un gros paiement d'abonnement prévient aussi trois jours avant, même sans ce délai choisi
    final vAmount = vEvent.item.amountCents;
    final vBig =
        pBigCents > 0 &&
        vEvent.kind == DueKind.renewal &&
        vEvent.item.family == DueFamily.subscription &&
        vAmount != null &&
        vAmount >= pBigCents;
    for (final vDays in {...vEvent.item.remindDays, if (vBig) bigPaymentDays}) {
      final vAt = DateTime(
        vEvent.date.year,
        vEvent.date.month,
        vEvent.date.day - vDays,
        vEvent.item.remindHour ?? pFamilyHours[vEvent.item.family] ?? pHour,
      );
      if (vAt.isAfter(pNow)) {
        rList.add(PlannedReminder(at: vAt, event: vEvent, days: vDays));
      }
    }
  }
  rList.sort((pA, pB) => pA.at.compareTo(pB.at));

  return rList.length > pMax ? rList.sublist(0, pMax) : rList;
}

/// À partir de ce nombre de rappels au même moment, une seule notification les résume.
const digestFrom = 3;

/// Rappels qui tombent au même moment.
class ReminderGroup {
  const ReminderGroup({required this.at, required this.reminders});

  final DateTime at;
  final List<PlannedReminder> reminders;

  /// Vrai quand une notification récapitulative remplace les rappels séparés.
  bool get isDigest => reminders.length >= digestFrom;
}

/// Rappels de [pReminders] réunis par moment, dans l'ordre. Un jour chargé donne ainsi une seule
/// notification au lieu d'une rafale.
List<ReminderGroup> groupReminders(List<PlannedReminder> pReminders) {
  final rGroups = <ReminderGroup>[];
  for (final vReminder in pReminders) {
    final vLast = rGroups.isEmpty ? null : rGroups.last;
    if (vLast != null && vLast.at == vReminder.at) {
      vLast.reminders.add(vReminder);
    } else {
      rGroups.add(ReminderGroup(at: vReminder.at, reminders: [vReminder]));
    }
  }

  return rGroups;
}
