/// Les revenus d'une année tirés des bulletins : un feu par mois (bulletin manquant, bon, à
/// regarder), le net imposable cumulé, l'impôt prélevé à la source et sa projection sur l'année,
/// à mettre en face de l'avis d'impôt. Ce sont des repères pour préparer la déclaration, pas un
/// calcul d'impôt.
library;

import 'payslips.dart';
import 'tax_history.dart';

/// État d'un mois : pas de bulletin, bulletin sans signalement, bulletin à regarder.
enum MonthLight { missing, ok, warn }

/// Un feu par mois de [pYear], de janvier (rang 0) à décembre (rang 11). Un signalement compte
/// sauf la simple prime, qui informe sans alerter.
List<MonthLight> monthLights(int pYear, List<PayslipFacts> pSlips, List<PayslipFinding> pFindings) {
  final vWithSlip = {
    for (final vSlip in pSlips)
      if (vSlip.period.year == pYear) vSlip.period.month,
  };
  final vWarn = {
    for (final vFinding in pFindings)
      if (vFinding.period.year == pYear && vFinding.kind != PayslipFindingKind.bonus)
        vFinding.period.month,
  };

  return [
    for (var vMonth = 1; vMonth <= 12; vMonth++)
      vWarn.contains(vMonth)
          ? MonthLight.warn
          : vWithSlip.contains(vMonth)
          ? MonthLight.ok
          : MonthLight.missing,
  ];
}

/// Les chiffres de l'année, en centimes.
class YearIncome {
  const YearIncome({
    required this.year,
    required this.months,
    this.taxableCents,
    required this.withheldCents,
    this.projectedWithheldCents,
    required this.bonusCents,
    this.previousTaxCents,
    this.noticeTaxCents,
  });

  final int year;

  /// Nombre de mois qui ont un bulletin.
  final int months;

  /// Net imposable cumulé : le dernier cumul lu, sinon la somme des mois lus ; null sans rien lu.
  final int? taxableCents;

  /// Impôt prélevé à la source depuis janvier, d'après l'écart net avant impôt et net payé.
  final int withheldCents;

  /// Impôt prélevé projeté sur douze mois ; null sans assez de mois (trois au moins) ou déjà
  /// complet.
  final int? projectedWithheldCents;
  final int bonusCents;

  /// Impôt de l'avis de l'année d'avant et de l'avis de cette année, s'ils sont saisis.
  final int? previousTaxCents;
  final int? noticeTaxCents;

  /// Prélevé de l'année (projeté si l'année n'est pas complète) moins l'impôt de l'avis : positif
  /// = trop prélevé, négatif = reste à payer ; null sans avis de cette année.
  int? get settlementCents {
    final vNotice = noticeTaxCents;
    if (vNotice == null) {
      return null;
    }

    return (projectedWithheldCents ?? withheldCents) - vNotice;
  }
}

const _projectionMinimumMonths = 3;

/// Résume l'année [pYear] d'une seule personne ; null sans bulletin cette année-là.
YearIncome? yearIncome(int pYear, List<PayslipFacts> pSlips, List<TaxNotice> pNotices) {
  final vSlips = [
    for (final vSlip in pSlips)
      if (vSlip.period.year == pYear) vSlip,
  ]..sort((pA, pB) => pA.period.compareTo(pB.period));
  if (vSlips.isEmpty) {
    return null;
  }
  final vMonths = {for (final vSlip in vSlips) vSlip.period.month}.length;
  final vCumul = vSlips.where((pOne) => (pOne.yearTaxableCents ?? 0) > 0).lastOrNull;
  final vMonthly = vSlips.where((pOne) => pOne.taxableCents != null);
  final vTaxable =
      vCumul?.yearTaxableCents ??
      (vMonthly.isEmpty ? null : vMonthly.fold<int>(0, (pSum, pOne) => pSum + pOne.taxableCents!));
  var vWithheld = 0;
  var vWithheldMonths = 0;
  for (final vSlip in vSlips) {
    final vBefore = vSlip.netBeforeTaxCents;
    final vNet = vSlip.netCents;
    if (vBefore != null && vNet != null && vBefore >= vNet) {
      vWithheld += vBefore - vNet;
      vWithheldMonths++;
    }
  }
  int? noticeTax(int pNoticeYear) =>
      pNotices.where((pOne) => pOne.year == pNoticeYear).firstOrNull?.taxCents;

  return YearIncome(
    year: pYear,
    months: vMonths,
    taxableCents: vTaxable,
    withheldCents: vWithheld,
    projectedWithheldCents: vMonths < 12 && vWithheldMonths >= _projectionMinimumMonths
        ? (vWithheld * 12 / vWithheldMonths).round()
        : null,
    bonusCents: vSlips.fold(0, (pSum, pOne) => pSum + pOne.bonusCents),
    previousTaxCents: noticeTax(pYear - 1),
    noticeTaxCents: noticeTax(pYear),
  );
}
