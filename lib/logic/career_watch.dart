/// Depuis combien de mois les signaux de « regarder ailleurs » restent allumés : recalculés mois par
/// mois à partir des seuls bulletins, sans rien stocker.
library;

import 'career.dart';
import 'job_overview.dart';
import 'payslip_job.dart';
import 'payslips.dart';

/// Nombre de mois d'affilée, jusqu'à [pNow] compris, où deux signaux au moins sont allumés ; 0 si
/// ce n'est pas le cas ce mois-ci. S'arrête à [pMaxMonths] et au premier mois sans bulletin lu.
int searchStreakMonths({
  required JobFacts? pJob,
  required List<PayslipFacts> pSlips,
  required int pActivityPercent,
  required DateTime pNow,
  int pMaxMonths = 12,
}) {
  var rStreak = 0;
  for (var vBack = 0; vBack < pMaxMonths; vBack++) {
    final vEnd = DateTime(pNow.year, pNow.month - vBack);
    final vUpTo = [
      for (final vSlip in pSlips)
        if (!vSlip.period.isAfter(vEnd)) vSlip,
    ];
    if (vUpTo.isEmpty) {
      break;
    }
    final vOverview = jobOverview(vUpTo, pActivityPercent: pActivityPercent);
    final vStatus = careerStatus(
      pJob: pJob,
      pSlips: vUpTo,
      pFullTimeGrossCents: vOverview?.fullTimeGrossCents ?? vOverview?.grossCents,
      pNow: vEnd,
    );
    if (jobSearchSignals(vStatus, vOverview?.grossChangePermille, vEnd).length < 2) {
      break;
    }
    rStreak++;
  }

  return rStreak;
}
