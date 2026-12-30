import '../logic/activity_log.dart';
import '../logic/career_watch.dart';
import '../logic/due.dart';
import '../logic/item.dart';
import '../logic/payslip_job.dart';
import '../logic/payslips.dart';
import 'items_controller.dart';

/// Mois d'affilée où deux signaux au moins sont allumés avant que le rappel parte.
const searchReminderMonths = 3;

/// Rappel doux « regarder les offres » : posé quand les signaux de carrière restent allumés
/// [searchReminderMonths] mois d'affilée, une seule fois par trimestre et par personne, arrêté dès
/// que les signaux s'éteignent. Rend vrai quand un rappel a été ajouté ou arrêté.
Future<bool> fillSearchReminder({
  required ItemsController pItems,
  required String pOwnerId,
  required List<PayslipFacts> pSlips,
  required JobFacts? pJob,
  required int pActivityPercent,
  required DateTime pNow,
  required String Function() pName,
  List<Future<void> Function()>? pUndo,
}) async {
  final vStreak = searchStreakMonths(
    pJob: pJob,
    pSlips: pSlips,
    pActivityPercent: pActivityPercent,
    pNow: pNow,
  );
  final vOwner = pOwnerId.isEmpty ? 'me' : pOwnerId;
  final vId = 'search-$vOwner-${pNow.year}-${(pNow.month - 1) ~/ 3}';
  final vKnown = pItems.allItems.where((pOne) => pOne.id == vId).firstOrNull;
  if (vStreak >= searchReminderMonths && vKnown == null) {
    await pItems.save(
      JalonItem(
        id: vId,
        family: DueFamily.warranty,
        name: pName(),
        purchased: DateTime(pNow.year - 1, pNow.month + 1),
        warrantyMonths: 12,
        remindDays: JalonItem.warrantyRemindDays,
        ownerId: pOwnerId,
      ),
    );
    pUndo?.add(() => pItems.remove(vId));
    noteActivity('emploi', 'rappel pour regarder les offres posé');

    return true;
  }
  if (vStreak == 0 && vKnown != null && !vKnown.stopped) {
    await pItems.save(vKnown.copyWith(stopped: true));
    pUndo?.add(() => pItems.save(vKnown));
    noteActivity('emploi', 'rappel pour regarder les offres arrêté : signaux éteints');

    return true;
  }

  return false;
}
