import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/contract_check.dart';
import 'package:jalon/logic/job_overview.dart';
import 'package:jalon/logic/payslip_job.dart';
import 'package:jalon/logic/work_contract.dart';

JobOverview overview({int? gross, int? fullTime, int activity = 100}) => JobOverview(
  period: DateTime(2026, 11),
  activityPercent: activity,
  grossCents: gross,
  fullTimeGrossCents: fullTime,
  bonusYearCents: 0,
);

void main() {
  final now = DateTime(2026, 12, 6);

  test('sans contrat, aucun écart', () {
    expect(
      contractGaps(pContract: null, pOverview: overview(gross: 300000), pJob: null, pNow: now),
      isEmpty,
    );
  });

  test('un bulletin dans la tolérance concorde', () {
    const vContract = WorkContract(monthlyGrossCents: 300000);

    expect(
      contractGaps(pContract: vContract, pOverview: overview(gross: 305000), pJob: null, pNow: now),
      isEmpty,
    );
  });

  test('un bulletin sous le contrat est signalé, au-dessus aussi', () {
    const vContract = WorkContract(monthlyGrossCents: 300000);

    expect(
      contractGaps(pContract: vContract, pOverview: overview(gross: 280000), pJob: null, pNow: now),
      [ContractGap.salaryBelow],
    );
    expect(
      contractGaps(pContract: vContract, pOverview: overview(gross: 330000), pJob: null, pNow: now),
      [ContractGap.salaryAbove],
    );
  });

  test('un contrat à temps partiel se compare au bulletin ramené à temps plein', () {
    const vContract = WorkContract(monthlyGrossCents: 240000, weeklyHours: 28);

    expect(
      contractGaps(
        pContract: vContract,
        pOverview: overview(gross: 240000, fullTime: 300000, activity: 80),
        pJob: null,
        pNow: now,
      ),
      isEmpty,
    );
    expect(contractFullTimeCents(vContract), 300000);
  });

  test('un contrat sous le minimum de la grille est signalé', () {
    final vJob = JobFacts(asOf: now, convention: 'Syntec', coefficient: '170');
    const vContract = WorkContract(monthlyGrossCents: 200000);

    expect(
      contractGaps(pContract: vContract, pOverview: null, pJob: vJob, pNow: now),
      [ContractGap.belowMinimum],
    );
  });

  test('un temps de travail différent est signalé, 39 heures valent un temps plein', () {
    expect(
      contractGaps(
        pContract: const WorkContract(weeklyHours: 28),
        pOverview: overview(activity: 100),
        pJob: null,
        pNow: now,
      ),
      [ContractGap.hoursDiffer],
    );
    expect(
      contractGaps(
        pContract: const WorkContract(weeklyHours: 39),
        pOverview: overview(activity: 100),
        pJob: null,
        pNow: now,
      ),
      isEmpty,
    );
    expect(contractActivityPercent(28), 80);
  });

  test('le contrôle demande un salaire ou une durée', () {
    expect(contractCanBeChecked(null), isFalse);
    expect(contractCanBeChecked(const WorkContract(noticeMonths: 3)), isFalse);
    expect(contractCanBeChecked(const WorkContract(weeklyHours: 35)), isTrue);
  });
}
