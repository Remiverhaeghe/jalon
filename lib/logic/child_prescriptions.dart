/// Renouvellement d'une ordonnance d'un enfant : un rappel une semaine avant la fin du traitement
/// pour avoir le temps de prendre rendez-vous. Rien de médical n'est conseillé ici : le nom saisi
/// reste sur le téléphone et la durée est celle que l'ordonnance indique.
library;

import 'child_vaccines.dart';

/// Durées proposées, en mois.
const prescriptionMonths = [1, 2, 3, 6, 12];

/// Jours de marge avant la fin de l'ordonnance.
const prescriptionLeadDays = 7;

/// Jour de fin d'une ordonnance commencée le [pStart] pour [pMonths] mois.
DateTime prescriptionEnd(DateTime pStart, int pMonths) => vaccineDue(pStart, pMonths);

/// Jour du rappel : une semaine avant la fin.
DateTime prescriptionReminder(DateTime pStart, int pMonths) {
  final vEnd = prescriptionEnd(pStart, pMonths);

  return DateTime(vEnd.year, vEnd.month, vEnd.day - prescriptionLeadDays);
}

/// Mois et année d'un jour, `03/2027`, pour distinguer deux renouvellements du même traitement.
String prescriptionStamp(DateTime pDay) => '${pDay.month.toString().padLeft(2, '0')}/${pDay.year}';

/// Une étape d'une ordonnance renouvelable : fin de la période, jour du rappel, et vrai pour la
/// dernière, après laquelle il faut revoir le médecin.
class PrescriptionStep {
  const PrescriptionStep({required this.end, required this.reminder, required this.last});

  final DateTime end;
  final DateTime reminder;
  final bool last;
}

/// Les étapes d'une ordonnance établie le [pStart] pour [pMonths] mois, renouvelable [pRenewals]
/// fois : une par période, sans celles dont la fin est déjà passée à la date [pNow].
List<PrescriptionStep> prescriptionSteps(
  DateTime pStart,
  int pMonths,
  int pRenewals,
  DateTime pNow,
) {
  final vToday = DateTime(pNow.year, pNow.month, pNow.day);
  final vSteps = <PrescriptionStep>[];
  for (var vPeriod = 1; vPeriod <= pRenewals + 1; vPeriod++) {
    final vEnd = prescriptionEnd(pStart, pMonths * vPeriod);
    if (vEnd.isBefore(vToday)) {
      continue;
    }
    vSteps.add(
      PrescriptionStep(
        end: vEnd,
        reminder: DateTime(vEnd.year, vEnd.month, vEnd.day - prescriptionLeadDays),
        last: vPeriod == pRenewals + 1,
      ),
    );
  }

  return vSteps;
}
