import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/job_overview.dart';
import 'package:jalon/logic/payslip_codec.dart';
import 'package:jalon/logic/payslip_reader.dart';
import 'package:jalon/logic/payslips.dart';

PayslipFacts _slip(
  int pYear,
  int pMonth, {
  int? gross,
  int? net,
  int? before,
  int? taxable,
  int bonus = 0,
}) => PayslipFacts(
  period: DateTime(pYear, pMonth),
  grossCents: gross,
  netCents: net,
  netBeforeTaxCents: before,
  taxableCents: taxable,
  bonusCents: bonus,
);

void main() {
  test('sans bulletin, pas de résumé', () {
    expect(jobOverview(const []), isNull);
  });

  test('temps partiel : le brut se ramène à temps plein', () {
    final vOne = jobOverview([_slip(2026, 11, gross: 160000)], pActivityPercent: 80)!;

    expect(vOne.activityPercent, 80);
    expect(vOne.fullTimeGrossCents, 200000);
    expect(jobOverview([_slip(2026, 11, gross: 160000)])!.fullTimeGrossCents, isNull);
    expect(
      jobOverview([_slip(2026, 11, gross: 160000)], pActivityPercent: 5)!.activityPercent,
      100,
    );
  });

  test('l\'impôt est l\'écart entre le net avant impôt et le net payé', () {
    final vOne = jobOverview([_slip(2026, 11, net: 150000, before: 157000, taxable: 170000)])!;

    expect(vOne.taxCents, 7000);
    expect(vOne.taxRatePermille, 41);
    expect(jobOverview([_slip(2026, 11, net: 150000)])!.taxCents, isNull);
    expect(jobOverview([_slip(2026, 11, net: 160000, before: 150000)])!.taxCents, isNull);
  });

  test(
    'l\'évolution se compare au même mois un an plus tôt, sinon au plus ancien d\'au moins un an',
    () {
      final vYear = jobOverview([
        _slip(2025, 6, gross: 100000),
        _slip(2025, 11, gross: 200000),
        _slip(2026, 11, gross: 210000),
      ])!;
      expect(vYear.grossChangePermille, 50);

      final vOld = jobOverview([_slip(2026, 1, gross: 100000), _slip(2026, 11, gross: 110000)])!;
      expect(vOld.grossChangePermille, isNull);

      final vFallback = jobOverview([
        _slip(2025, 8, gross: 100000),
        _slip(2026, 11, gross: 110000),
      ])!;
      expect(vFallback.grossChangePermille, 100);
    },
  );

  test('les primes de l\'année du dernier bulletin s\'additionnent', () {
    final vOne = jobOverview([
      _slip(2025, 12, bonus: 9000),
      _slip(2026, 3, bonus: 1000),
      _slip(2026, 11, bonus: 2500),
    ])!;

    expect(vOne.bonusYearCents, 3500);
  });

  test('les soldes de congés viennent du dernier bulletin', () {
    final vOne = jobOverview([
      PayslipFacts(period: DateTime(2026, 11), leaveCurBalance: 1250, leavePrevBalance: 300),
    ])!;

    expect(vOne.leaveCurCenti, 1250);
    expect(vOne.leavePrevCenti, 300);
  });

  test('le net avant impôt se lit et se range', () {
    final vSlip = readPayslip(
      'Salaire de base 151,67 12.0000 1 820.04\n'
      'Net à payer avant impôt sur le revenu 1 500.00\n'
      'Net payé 1 440.00\n',
      DateTime(2026, 11),
    )!;

    expect(vSlip.netBeforeTaxCents, 150000);
    expect(vSlip.netCents, 144000);
    expect(payslipFromJson(payslipToJson(vSlip))!.netBeforeTaxCents, 150000);
  });

  test('le taux simulé : brut proportionnel à temps plein, net au même rapport', () {
    final vOne = jobOverview([_slip(2026, 11, gross: 160000, net: 120000)], pActivityPercent: 80)!;

    final vFull = simulateActivity(vOne, 100)!;
    expect(vFull.grossCents, 200000);
    expect(vFull.netCents, 150000);
    final vHalf = simulateActivity(vOne, 50)!;
    expect(vHalf.grossCents, 100000);
    expect(vHalf.netCents, 75000);
    expect(simulateActivity(vOne, 80)!.grossCents, 160000);
    expect(simulateActivity(vOne, 5), isNull);
    expect(simulateActivity(jobOverview([_slip(2026, 11)])!, 80), isNull);
    expect(simulateActivity(jobOverview([_slip(2026, 11, gross: 100000)])!, 90)!.netCents, isNull);
  });

  test('le taux d\'activité et le prélèvement écrits sur le bulletin se lisent', () {
    final vSlip = readPayslip(
      'Salaire de base 121,34 12.0000 1 456.08\n'
      'Temps partiel : 80 %\n'
      'Taux personnalisé de prélèvement à la source 4,3 %\n',
      DateTime(2026, 11),
    )!;

    expect(vSlip.activityPercent, 80);
    expect(vSlip.withholdingPermille, 43);
    final vBack = payslipFromJson(payslipToJson(vSlip))!;
    expect(vBack.activityPercent, 80);
    expect(vBack.withholdingPermille, 43);
    final vOne = jobOverview([vSlip], pActivityPercent: 100)!;
    expect(vOne.activityPercent, 80);
    expect(vOne.taxRatePermille, 43);
  });

  test('un taux d\'activité absurde ou absent ne se lit pas', () {
    expect(
      readPayslip(
        'Salaire de base 1 12.0000 100.00\nTemps partiel 250 %\n',
        DateTime(2026, 11),
      )!.activityPercent,
      isNull,
    );
    expect(
      readPayslip('Salaire de base 1 12.0000 100.00\n', DateTime(2026, 11))!.activityPercent,
      isNull,
    );
    expect(
      readPayslip(
        'Salaire de base 1 12.0000 100.00\nTaux neutre 90 %\n',
        DateTime(2026, 11),
      )!.withholdingPermille,
      isNull,
    );
  });

  test('l\'intéressement de l\'année se cumule et le net avant impôt est gardé', () {
    final vOne = jobOverview([
      PayslipFacts(period: DateTime(2025, 12), profitShareCents: 90000),
      PayslipFacts(period: DateTime(2026, 3), profitShareCents: 20000),
      PayslipFacts(
        period: DateTime(2026, 11),
        profitShareCents: 15000,
        grossCents: 300000,
        netBeforeTaxCents: 240000,
      ),
    ])!;

    expect(vOne.profitShareYearCents, 35000);
    expect(vOne.netBeforeTaxCents, 240000);
  });
}
