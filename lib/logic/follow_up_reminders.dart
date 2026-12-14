import 'pending.dart';

/// Rappel de relance d'une démarche partie sans réponse.
class FollowUpReminder {
  const FollowUpReminder({required this.at, required this.title, required this.days});

  /// Moment de la notification, heure locale.
  final DateTime at;

  /// Titre de la démarche.
  final String title;

  /// Jours sans réponse à ce moment-là.
  final int days;

  @override
  bool operator ==(Object pOther) =>
      pOther is FollowUpReminder && pOther.at == at && pOther.title == title && pOther.days == days;

  @override
  int get hashCode => Object.hash(at, title, days);
}

/// Un rappel par démarche en attente, le jour où elle atteint [pAfterDays] jours sans réponse, à
/// [pHour] heures. Ceux déjà passés sont écartés : la section « Démarches en cours » de l'accueil
/// montre déjà celles à relancer. Les plus proches d'abord, [pMax] au plus.
List<FollowUpReminder> followUpReminders(
  Iterable<PendingTodo> pPending,
  DateTime pNow, {
  required int pAfterDays,
  int pHour = 9,
  int pMax = 20,
}) {
  final rList = <FollowUpReminder>[];
  for (final vOne in pPending) {
    final vSent = vOne.todo.sentOn;
    if (vSent == null) {
      continue;
    }
    final vAt = DateTime(vSent.year, vSent.month, vSent.day + pAfterDays, pHour);
    if (vAt.isAfter(pNow)) {
      rList.add(FollowUpReminder(at: vAt, title: vOne.todo.title, days: pAfterDays));
    }
  }
  rList.sort((pA, pB) => pA.at.compareTo(pB.at));

  return rList.length > pMax ? rList.sublist(0, pMax) : rList;
}
