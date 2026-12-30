/// La courbe du salaire sur les derniers mois : un point par bulletin (le brut, sinon le net),
/// du plus ancien au plus récent.
library;

import 'payslips.dart';

class SalaryPoint {
  const SalaryPoint({required this.period, required this.cents});

  final DateTime period;
  final int cents;
}

/// Les points des [pMonths] derniers mois du dernier bulletin de [pSlips] (douze par défaut), un
/// bulletin sans brut ni net est laissé de côté. Vide quand il y a moins de deux points : une
/// courbe d'un seul point ne dit rien.
List<SalaryPoint> salaryTrend(List<PayslipFacts> pSlips, {int pMonths = 12}) {
  final vSorted = [...pSlips]..sort((pA, pB) => pA.period.compareTo(pB.period));
  if (vSorted.isEmpty) {
    return const [];
  }
  final vLast = vSorted.last.period;
  final vStart = DateTime(vLast.year, vLast.month - pMonths + 1);
  final rPoints = [
    for (final vSlip in vSorted)
      if (!vSlip.period.isBefore(vStart) && (vSlip.grossCents ?? vSlip.netCents) != null)
        SalaryPoint(period: vSlip.period, cents: (vSlip.grossCents ?? vSlip.netCents)!),
  ];

  return rPoints.length < 2 ? const [] : rPoints;
}
