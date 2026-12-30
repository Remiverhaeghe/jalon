import '../logic/activity_log.dart';
import '../logic/item.dart';
import '../logic/due.dart';
import '../logic/leave_planner.dart';
import '../logic/payslips.dart';
import 'items_controller.dart';

/// Échéance « congés de la période précédente à poser avant le 31 mai », posée à la lecture d'un
/// bulletin qui montre un solde N-1 ; arrêtée quand ce solde tombe à zéro. Un seul rappel par
/// personne et par période. Rend vrai quand un rappel a été ajouté ou arrêté.
Future<bool> fillLeaveReminder({
  required ItemsController pItems,
  required String pOwnerId,
  required PayslipFacts pSlip,
  required String Function(DateTime end) pName,
  List<Future<void> Function()>? pUndo,
}) async {
  final vBalance = pSlip.leavePrevBalance;
  if (vBalance == null) {
    return false;
  }
  final vEnd = leavePeriodEnd(pSlip.period);
  final vId = 'leave-${pOwnerId.isEmpty ? 'me' : pOwnerId}-${vEnd.year}';
  final vKnown = pItems.allItems.where((pOne) => pOne.id == vId).firstOrNull;
  if (vBalance > 0 && vKnown == null) {
    await pItems.save(
      JalonItem(
        id: vId,
        family: DueFamily.warranty,
        name: pName(vEnd),
        purchased: DateTime(vEnd.year - 1, vEnd.month, vEnd.day),
        warrantyMonths: 12,
        remindDays: JalonItem.warrantyRemindDays,
        ownerId: pOwnerId,
      ),
    );
    pUndo?.add(() => pItems.remove(vId));
    noteActivity('emploi', 'rappel de congés posé pour la fin de période');

    return true;
  }
  if (vBalance <= 0 && vKnown != null && !vKnown.stopped) {
    await pItems.save(vKnown.copyWith(stopped: true));
    pUndo?.add(() => pItems.save(vKnown));
    noteActivity('emploi', 'rappel de congés arrêté : solde à zéro');

    return true;
  }

  return false;
}
