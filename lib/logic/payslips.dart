/// Ce qu'on lit sur un bulletin de paie, pour le comparer à ceux d'à côté. Les congés sont en
/// centièmes de jour (14,58 jours = 1458), le taux horaire en dix-millièmes d'euro.
class PayslipFacts {
  const PayslipFacts({
    required this.period,
    this.baseCents,
    this.rateTenThousandths,
    this.bonusCents = 0,
    this.profitShareCents = 0,
    this.leavePrevAcquired,
    this.leavePrevTaken,
    this.leavePrevBalance,
    this.leaveCurAcquired,
    this.leaveCurTaken,
    this.leaveCurBalance,
    this.netCents,
    this.ownerId = '',
    this.grossCents,
    this.taxableCents,
    this.employerCostCents,
    this.yearGrossCents,
    this.yearTaxableCents,
    this.netBeforeTaxCents,
    this.activityPercent,
    this.withholdingPermille,
    this.smicPercent,
  });

  /// Mois du bulletin, ramené au 1er du mois.
  final DateTime period;

  /// Salaire de base, sans les primes.
  final int? baseCents;
  final int? rateTenThousandths;

  /// Primes du mois (prime de fin d'année, par exemple).
  final int bonusCents;

  /// Intéressement et participation versés avec ce bulletin (lignes qui portent ces mots seuls).
  final int profitShareCents;

  /// Congés de la période qui vient de se terminer (N-1).
  final int? leavePrevAcquired;
  final int? leavePrevTaken;
  final int? leavePrevBalance;

  /// Congés de la période en cours (N).
  final int? leaveCurAcquired;
  final int? leaveCurTaken;
  final int? leaveCurBalance;

  /// Net payé (après impôt à la source), celui qui arrive sur le compte ; null quand il n'est pas saisi.
  final int? netCents;

  /// Profil à qui appartient le bulletin ; vide pour « moi » (voir `Profile.meId`).
  final String ownerId;

  /// Salaire brut du mois, net imposable du mois et coût global pour l'employeur (ligne « mensuel »).
  final int? grossCents;
  final int? taxableCents;
  final int? employerCostCents;

  /// Cumul de l'année jusqu'à ce bulletin : brut et net imposable (ligne « annuel »), qui rejoignent
  /// l'avis d'impôt quand le bulletin est celui de décembre.
  final int? yearGrossCents;
  final int? yearTaxableCents;

  /// Net à payer avant l'impôt prélevé à la source ; l'écart avec le net payé est l'impôt du mois.
  final int? netBeforeTaxCents;

  /// Taux d'activité écrit sur le bulletin (80 pour un 80 %) ; null quand il n'y est pas.
  final int? activityPercent;

  /// Taux de prélèvement à la source écrit sur le bulletin, en pour mille (43 pour 4,3 %).
  final int? withholdingPermille;

  /// Part du SMIC écrite sur le bulletin (« % SMIC »), en pour cent arrondi ; null quand absente.
  final int? smicPercent;

  /// Le même bulletin, rangé chez [pOwnerId].
  PayslipFacts withOwner(String pOwnerId) => PayslipFacts(
    period: period,
    baseCents: baseCents,
    rateTenThousandths: rateTenThousandths,
    bonusCents: bonusCents,
    profitShareCents: profitShareCents,
    leavePrevAcquired: leavePrevAcquired,
    leavePrevTaken: leavePrevTaken,
    leavePrevBalance: leavePrevBalance,
    leaveCurAcquired: leaveCurAcquired,
    leaveCurTaken: leaveCurTaken,
    leaveCurBalance: leaveCurBalance,
    netCents: netCents,
    ownerId: pOwnerId,
    grossCents: grossCents,
    taxableCents: taxableCents,
    employerCostCents: employerCostCents,
    yearGrossCents: yearGrossCents,
    yearTaxableCents: yearTaxableCents,
    netBeforeTaxCents: netBeforeTaxCents,
    activityPercent: activityPercent,
    withholdingPermille: withholdingPermille,
    smicPercent: smicPercent,
  );
}

/// Ce qu'un contrôle de bulletins peut signaler.
enum PayslipFindingKind {
  rateRaise,
  rateDrop,
  baseDrop,
  bonus,
  leaveBalanceMismatch,
  leaveAcquisitionGap,
  leaveTakenDecreased,
  leaveRolloverMismatch,
  leaveExpiring,
  belowMinimum,
}

/// Un point à regarder : le mois concerné, la nature et, quand ça a un sens, une valeur (écart en
/// pour cent ×100 pour un taux, centièmes de jour pour un congé, centimes pour une prime) et la
/// valeur attendue.
class PayslipFinding {
  const PayslipFinding({required this.kind, required this.period, this.value, this.expected});

  final PayslipFindingKind kind;
  final DateTime period;
  final int? value;
  final int? expected;
}

/// Mois où la période de congés commence et finit (juin à mai en France pour la plupart des
/// entreprises).
const leaveYearStartMonth = 6;
const leaveYearEndMonth = 5;

/// Congés supplémentaires pour ancienneté de la convention Syntec (IDCC 1486), en centièmes de
/// jour ouvré : 1 jour à 5 ans, 2 à 10 ans, 3 à 15 ans, 4 à 20 ans, l'ancienneté étant appréciée au
/// 1er mai (ouverture de la période de congés) selon le code du travail numérique.
int syntecSeniorityLeaveCenti(DateTime pEntry, int pYear) {
  final vOpening = DateTime(pYear, 5);
  var vYears = vOpening.year - pEntry.year;
  if (DateTime(pEntry.year + vYears, pEntry.month, pEntry.day).isAfter(vOpening)) {
    vYears--;
  }
  final rCenti = vYears >= 20
      ? 400
      : vYears >= 15
      ? 300
      : vYears >= 10
      ? 200
      : vYears >= 5
      ? 100
      : 0;

  return rCenti;
}

/// Contrôle des bulletins : taux, primes et congés, d'un mois sur l'autre.
///
/// [pAnnualLeaveCenti] est le droit annuel en centièmes de jour (25 jours = 2500) ; l'acquisition
/// attendue par mois en est le douzième. Les bulletins doivent se suivre : un mois manquant
/// n'est pas comparé à celui d'avant. [pMinimumBaseCents] est le salaire de base mensuel minimal
/// de la convention pour les heures travaillées, à lire dans la grille en vigueur : sans lui, ce
/// contrôle n'a pas lieu.
List<PayslipFinding> analyzePayslips(
  List<PayslipFacts> pSlips, {
  int pAnnualLeaveCenti = 2500,
  int pExpiryWarningMonths = 3,
  int? pMinimumBaseCents,
}) {
  final vSlips = [...pSlips]..sort((pA, pB) => pA.period.compareTo(pB.period));
  final rFindings = <PayslipFinding>[];
  final vMonthly = (pAnnualLeaveCenti / 12).round();

  for (var vIndex = 0; vIndex < vSlips.length; vIndex++) {
    final vSlip = vSlips[vIndex];
    final vPrevious = vIndex > 0 && _isNextMonth(vSlips[vIndex - 1].period, vSlip.period)
        ? vSlips[vIndex - 1]
        : null;

    if (vSlip.bonusCents > 0) {
      rFindings.add(
        PayslipFinding(
          kind: PayslipFindingKind.bonus,
          period: vSlip.period,
          value: vSlip.bonusCents,
        ),
      );
    }
    _checkLeaveBalances(vSlip, rFindings);
    final vBase = vSlip.baseCents;
    if (pMinimumBaseCents != null && vBase != null && vBase < pMinimumBaseCents) {
      rFindings.add(
        PayslipFinding(
          kind: PayslipFindingKind.belowMinimum,
          period: vSlip.period,
          value: vBase,
          expected: pMinimumBaseCents,
        ),
      );
    }
    if (vPrevious != null) {
      _checkPay(vPrevious, vSlip, rFindings);
      _checkLeave(vPrevious, vSlip, vMonthly, rFindings);
    }
  }
  _checkExpiry(vSlips, pExpiryWarningMonths, rFindings);

  return rFindings;
}

bool _isNextMonth(DateTime pFrom, DateTime pTo) =>
    DateTime(pFrom.year, pFrom.month + 1) == DateTime(pTo.year, pTo.month);

/// Écart de [pTo] sur [pFrom] en centièmes de pour cent (5,18 % = 518).
int _percentChange(int pFrom, int pTo) => ((pTo - pFrom) * 10000 / pFrom).round();

void _checkPay(PayslipFacts pPrev, PayslipFacts pSlip, List<PayslipFinding> pOut) {
  final vFrom = pPrev.rateTenThousandths;
  final vTo = pSlip.rateTenThousandths;
  if (vFrom != null && vTo != null && vFrom > 0 && vFrom != vTo) {
    pOut.add(
      PayslipFinding(
        kind: vTo > vFrom ? PayslipFindingKind.rateRaise : PayslipFindingKind.rateDrop,
        period: pSlip.period,
        value: _percentChange(vFrom, vTo),
      ),
    );
    return;
  }
  final vBaseFrom = pPrev.baseCents;
  final vBaseTo = pSlip.baseCents;
  if (vBaseFrom != null && vBaseTo != null && vBaseTo < vBaseFrom) {
    // Même taux, base plus faible : moins d'heures payées (absence, mois incomplet)
    pOut.add(
      PayslipFinding(
        kind: PayslipFindingKind.baseDrop,
        period: pSlip.period,
        value: _percentChange(vBaseFrom, vBaseTo),
      ),
    );
  }
}

void _checkLeaveBalances(PayslipFacts pSlip, List<PayslipFinding> pOut) {
  final vPairs = [
    (pSlip.leavePrevAcquired, pSlip.leavePrevTaken, pSlip.leavePrevBalance),
    (pSlip.leaveCurAcquired, pSlip.leaveCurTaken, pSlip.leaveCurBalance),
  ];
  for (final (vAcquired, vTaken, vBalance) in vPairs) {
    if (vAcquired != null && vBalance != null) {
      final vExpected = vAcquired - (vTaken ?? 0);
      if ((vExpected - vBalance).abs() > 1) {
        pOut.add(
          PayslipFinding(
            kind: PayslipFindingKind.leaveBalanceMismatch,
            period: pSlip.period,
            value: vBalance,
            expected: vExpected,
          ),
        );
      }
    }
  }
}

void _checkLeave(PayslipFacts pPrev, PayslipFacts pSlip, int pMonthly, List<PayslipFinding> pOut) {
  final vCur = pSlip.leaveCurAcquired;
  final vBefore = pPrev.leaveCurAcquired;

  if (pSlip.period.month == leaveYearStartMonth) {
    // Changement de période : le N du mois dernier devient le N-1, et N repart d'un mois acquis
    final vRolled = pSlip.leavePrevAcquired;
    if (vBefore != null && vRolled != null && (vRolled - vBefore).abs() > 1) {
      pOut.add(
        PayslipFinding(
          kind: PayslipFindingKind.leaveRolloverMismatch,
          period: pSlip.period,
          value: vRolled,
          expected: vBefore,
        ),
      );
    }
    if (vCur != null && (vCur - pMonthly).abs() > 1) {
      pOut.add(
        PayslipFinding(
          kind: PayslipFindingKind.leaveAcquisitionGap,
          period: pSlip.period,
          value: vCur,
          expected: pMonthly,
        ),
      );
    }

    return;
  }
  if (vCur != null && vBefore != null && (vCur - vBefore - pMonthly).abs() > 1) {
    pOut.add(
      PayslipFinding(
        kind: PayslipFindingKind.leaveAcquisitionGap,
        period: pSlip.period,
        value: vCur - vBefore,
        expected: pMonthly,
      ),
    );
  }
  final vTakenBefore = pPrev.leaveCurTaken ?? 0;
  final vTaken = pSlip.leaveCurTaken ?? 0;
  if (vTaken < vTakenBefore) {
    pOut.add(
      PayslipFinding(
        kind: PayslipFindingKind.leaveTakenDecreased,
        period: pSlip.period,
        value: vTaken,
        expected: vTakenBefore,
      ),
    );
  }
}

/// Congés N-1 qui risquent de tomber à la fin de la période : à signaler sur le dernier bulletin
/// quand on est dans les derniers mois avant la fin de la période.
void _checkExpiry(List<PayslipFacts> pSlips, int pMonths, List<PayslipFinding> pOut) {
  if (pSlips.isEmpty) {
    return;
  }
  final vLast = pSlips.last;
  final vBalance = vLast.leavePrevBalance;
  if (vBalance == null || vBalance <= 0 || vLast.period.month == leaveYearStartMonth) {
    return;
  }
  final vMonthsLeft = (leaveYearEndMonth - vLast.period.month + 12) % 12;
  if (vMonthsLeft < pMonths) {
    pOut.add(
      PayslipFinding(kind: PayslipFindingKind.leaveExpiring, period: vLast.period, value: vBalance),
    );
  }
}

/// Contrôle fait séparément pour chaque profil : les bulletins de deux personnes ne se comparent
/// pas entre eux. Les signalements sortent regroupés par profil, dans l'ordre des mois.
List<PayslipFinding> analyzePayslipsByOwner(
  List<PayslipFacts> pSlips, {
  int pAnnualLeaveCenti = 2500,
  int pExpiryWarningMonths = 3,
  int? pMinimumBaseCents,
}) {
  final vByOwner = <String, List<PayslipFacts>>{};
  for (final vSlip in pSlips) {
    vByOwner.putIfAbsent(vSlip.ownerId, () => []).add(vSlip);
  }

  return [
    for (final vGroup in vByOwner.values)
      ...analyzePayslips(
        vGroup,
        pAnnualLeaveCenti: pAnnualLeaveCenti,
        pExpiryWarningMonths: pExpiryWarningMonths,
        pMinimumBaseCents: pMinimumBaseCents,
      ),
  ];
}
