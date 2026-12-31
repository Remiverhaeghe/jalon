import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/job_overview.dart';
import 'package:jalon/logic/offer_compare.dart';

JobOverview _overview({int? gross = 300000, int? net = 225000, int activity = 100, int? full}) =>
    JobOverview(
      period: DateTime(2026, 11),
      activityPercent: activity,
      grossCents: gross,
      fullTimeGrossCents: full,
      netCents: net,
      bonusYearCents: 0,
    );

void main() {
  test('une offre plus haute : écart, net au même rapport, minimum atteint', () {
    final vOffer = compareOffer(
      pOverview: _overview(),
      pAnnualGrossCents: 4320000,
      pMinimumCents: 330000,
    )!;

    expect(vOffer.monthlyGrossCents, 360000);
    expect(vOffer.fullTimeMonthlyCents, 360000);
    expect(vOffer.currentFullTimeCents, 300000);
    expect(vOffer.diffCents, 60000);
    expect(vOffer.diffPermille, 200);
    expect(vOffer.verdict, OfferVerdict.above);
    expect(vOffer.monthlyNetCents, 270000);
    expect(vOffer.aboveMinimum, isTrue);
  });

  test('treize mois et temps partiel : ramené à temps plein, comparé à aujourd\'hui à 80 %', () {
    final vOffer = compareOffer(
      pOverview: _overview(gross: 240000, net: 180000, activity: 80, full: 300000),
      pAnnualGrossCents: 3120000,
      pMonths: 13,
      pActivityPercent: 80,
    )!;

    expect(vOffer.monthlyGrossCents, 240000);
    expect(vOffer.fullTimeMonthlyCents, 300000);
    expect(vOffer.currentFullTimeCents, 300000);
    expect(vOffer.diffCents, 0);
    expect(vOffer.verdict, OfferVerdict.similar);
    expect(vOffer.aboveMinimum, isNull);
  });

  test('une offre plus basse, sous le minimum, sans net lu', () {
    final vOffer = compareOffer(
      pOverview: _overview(net: null),
      pAnnualGrossCents: 3000000,
      pMinimumCents: 330000,
    )!;

    expect(vOffer.verdict, OfferVerdict.below);
    expect(vOffer.monthlyNetCents, isNull);
    expect(vOffer.aboveMinimum, isFalse);
  });

  test('sans brut, sans offre, mois ou taux hors plage : rien', () {
    expect(compareOffer(pOverview: _overview(gross: null), pAnnualGrossCents: 100), isNull);
    expect(compareOffer(pOverview: _overview(gross: 0), pAnnualGrossCents: 100), isNull);
    expect(compareOffer(pOverview: _overview(), pAnnualGrossCents: 0), isNull);
    expect(compareOffer(pOverview: _overview(), pAnnualGrossCents: 100, pMonths: 14), isNull);
    expect(
      compareOffer(pOverview: _overview(), pAnnualGrossCents: 100, pActivityPercent: 5),
      isNull,
    );
  });

  test('avantages et congés : net plus avantages à temps plein, écart de jours', () {
    final vOffer = compareOffer(
      pOverview: _overview(),
      pAnnualGrossCents: 4320000,
      pBenefitsCents: 10000,
      pCurrentBenefitsCents: 4000,
      pLeaveDays: 27,
      pCurrentLeaveDays: 25,
    )!;

    expect(vOffer.totalDiffCents, 51000);
    expect(vOffer.leaveDiffDays, 2);
  });

  test('sans net ou sans congés renseignés : pas d\'écart total ni de jours', () {
    final vNoNet = compareOffer(
      pOverview: _overview(net: null),
      pAnnualGrossCents: 4320000,
      pLeaveDays: 27,
    )!;

    expect(vNoNet.totalDiffCents, isNull);
    expect(vNoNet.leaveDiffDays, isNull);
  });

  test('à temps partiel, le net se compare à temps plein des deux côtés', () {
    final vOffer = compareOffer(
      pOverview: _overview(gross: 240000, net: 180000, activity: 80, full: 300000),
      pAnnualGrossCents: 3456000,
      pActivityPercent: 80,
    )!;

    expect(vOffer.monthlyGrossCents, 288000);
    expect(vOffer.totalDiffCents, 45000);
  });

  test('avec un taux de prélèvement, le net part du net avant impôt', () {
    final vOverview = JobOverview(
      period: DateTime(2026, 11),
      activityPercent: 100,
      grossCents: 300000,
      netCents: 225000,
      netBeforeTaxCents: 240000,
      bonusYearCents: 0,
    );
    final vOffer = compareOffer(
      pOverview: vOverview,
      pAnnualGrossCents: 4320000,
      pTaxPermille: 100,
    )!;

    // 360 000 × 240 000 / 300 000 = 288 000, moins 10 % d'impôt
    expect(vOffer.monthlyNetCents, 259200);
    expect(vOffer.totalDiffCents, 259200 - 225000);
  });

  test('un taux absurde ou sans net avant impôt : le net suit l\'ancien rapport', () {
    final vOffer = compareOffer(
      pOverview: _overview(),
      pAnnualGrossCents: 4320000,
      pTaxPermille: 100,
    )!;
    final vAbsurd = compareOffer(
      pOverview: JobOverview(
        period: DateTime(2026, 11),
        activityPercent: 100,
        grossCents: 300000,
        netCents: 225000,
        netBeforeTaxCents: 240000,
        bonusYearCents: 0,
      ),
      pAnnualGrossCents: 4320000,
      pTaxPermille: 900,
    )!;

    expect(vOffer.monthlyNetCents, 270000);
    expect(vAbsurd.monthlyNetCents, 270000);
  });

  test('les indicateurs en plus : année, valeur des congés, brut horaire', () {
    final vOffer = compareOffer(
      pOverview: _overview(),
      pAnnualGrossCents: 4320000,
      pLeaveDays: 27,
      pCurrentLeaveDays: 25,
    )!;

    expect(vOffer.totalDiffCents, 45000);
    expect(vOffer.yearTotalDiffCents, 540000);
    expect(vOffer.leaveDiffDays, 2);
    expect(vOffer.leaveValueCents, 39633);
    expect(vOffer.hourlyCents, 2374);
  });

  test('sans net ni congés connus, ces indicateurs restent vides', () {
    final vOffer = compareOffer(pOverview: _overview(net: null), pAnnualGrossCents: 4320000)!;

    expect(vOffer.yearTotalDiffCents, isNull);
    expect(vOffer.leaveValueCents, isNull);
    expect(vOffer.hourlyCents, 2374);
  });
}
