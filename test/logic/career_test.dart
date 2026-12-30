import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/career.dart';
import 'package:jalon/logic/payslip_job.dart';
import 'package:jalon/logic/payslips.dart';

PayslipFacts _slip(int pYear, int pMonth, int pBase, {int bonus = 0}) =>
    PayslipFacts(period: DateTime(pYear, pMonth), baseCents: pBase, bonusCents: bonus);

JobFacts _job({String? coefficient = '150', String? convention = 'Syntec', DateTime? entered}) =>
    JobFacts(
      asOf: DateTime(2026),
      coefficient: coefficient,
      convention: convention,
      enteredOn: entered,
    );

void main() {
  final vNow = DateTime(2026, 12, 15);

  test('la place entre le niveau et le suivant, et ce qu\'il manque', () {
    final vStatus = careerStatus(
      pJob: _job(),
      pSlips: const [],
      pFullTimeGrossCents: 350000,
      pNow: vNow,
    );

    expect(vStatus.level!.coefficient, 150);
    expect(vStatus.nextLevel!.coefficient, 170);
    expect(vStatus.progressPercent, 60);
    expect(vStatus.gapToNextCents, 15000);
    expect(vStatus.lastRaise, isNull);
    expect(vStatus.monthsSinceRaise(vNow), isNull);
    expect(vStatus.seniorityMonths, isNull);
  });

  test('au-dessus du suivant : 100 % et rien à combler ; sous le niveau : 0 %', () {
    final vAbove = careerStatus(
      pJob: _job(),
      pSlips: const [],
      pFullTimeGrossCents: 400000,
      pNow: vNow,
    );
    final vBelow = careerStatus(
      pJob: _job(),
      pSlips: const [],
      pFullTimeGrossCents: 300000,
      pNow: vNow,
    );

    expect(vAbove.progressPercent, 100);
    expect(vAbove.gapToNextCents, 0);
    expect(vBelow.progressPercent, 0);
  });

  test('hors Syntec, sans coefficient ou au sommet : pas de niveau suivant', () {
    for (final vJob in [
      _job(convention: 'Autre'),
      _job(coefficient: null),
      _job(coefficient: '270'),
    ]) {
      final vStatus = careerStatus(
        pJob: vJob,
        pSlips: const [],
        pFullTimeGrossCents: 350000,
        pNow: vNow,
      );

      expect(vStatus.progressPercent, isNull);
      expect(vStatus.gapToNextCents, isNull);
    }
    final vNoJob = careerStatus(
      pJob: null,
      pSlips: const [],
      pFullTimeGrossCents: null,
      pNow: vNow,
    );
    expect(vNoJob.level, isNull);
  });

  test('les hausses du salaire de base, la dernière et le nombre sur deux ans', () {
    final vStatus = careerStatus(
      pJob: _job(entered: DateTime(2020, 3)),
      pSlips: [
        _slip(2023, 5, 200000),
        _slip(2024, 1, 210000),
        _slip(2024, 2, 210200),
        _slip(2025, 6, 220000),
        _slip(2025, 7, 220000, bonus: 50000),
        _slip(2026, 9, 230000),
        _slip(2026, 10, 230000),
      ],
      pFullTimeGrossCents: 230000,
      pNow: vNow,
    );

    expect(vStatus.lastRaise, DateTime(2026, 9));
    expect(vStatus.monthsSinceRaise(vNow), 3);
    expect(vStatus.raisesLastTwoYears, 2);
    expect(vStatus.seniorityMonths, 81);
  });

  test('sans salaire de base, le brut sans les primes sert ; un bulletin vide est ignoré', () {
    final vStatus = careerStatus(
      pJob: _job(entered: DateTime(2027)),
      pSlips: const [
        PayslipFacts(period: DateTime(2026, 1), grossCents: 250000, bonusCents: 50000),
        PayslipFacts(period: DateTime(2026, 2), grossCents: 210000),
        PayslipFacts(period: DateTime(2026, 3)),
        PayslipFacts(period: DateTime(2026, 4), grossCents: 230000),
      ],
      pFullTimeGrossCents: null,
      pNow: vNow,
    );

    expect(vStatus.lastRaise, DateTime(2026, 4));
    expect(vStatus.raisesLastTwoYears, 2);
    expect(vStatus.seniorityMonths, isNull);
  });

  group('jobSearchSignals', () {
    test('rien à signaler quand une hausse est récente et le brut monte', () {
      final vStatus = careerStatus(
        pJob: _job(),
        pSlips: [_slip(2026, 1, 200000), _slip(2026, 6, 210000)],
        pFullTimeGrossCents: 330000,
        pNow: vNow,
      );

      expect(jobSearchSignals(vStatus, 50, vNow), isEmpty);
    });

    test('aucune hausse depuis deux ans, brut figé', () {
      final vStatus = careerStatus(
        pJob: _job(),
        pSlips: [_slip(2024, 6, 200000), _slip(2024, 7, 210000), _slip(2026, 6, 210000)],
        pFullTimeGrossCents: 330000,
        pNow: vNow,
      );

      expect(vStatus.spanMonths, 24);
      expect(jobSearchSignals(vStatus, 0, vNow), [
        JobSearchSignal.noRaise,
        JobSearchSignal.noGrowth,
      ]);
    });

    test('aucune hausse lue en deux ans de bulletins, collé au niveau suivant', () {
      final vStatus = careerStatus(
        pJob: _job(),
        pSlips: [_slip(2024, 6, 200000), _slip(2026, 6, 200000)],
        pFullTimeGrossCents: 362000,
        pNow: vNow,
      );

      expect(jobSearchSignals(vStatus, null, vNow), [
        JobSearchSignal.noRaise,
        JobSearchSignal.levelCeiling,
      ]);
    });

    test('peu de bulletins : pas de signal de hausse', () {
      final vStatus = careerStatus(
        pJob: _job(),
        pSlips: [_slip(2026, 6, 200000)],
        pFullTimeGrossCents: 330000,
        pNow: vNow,
      );

      expect(vStatus.spanMonths, 0);
      expect(jobSearchSignals(vStatus, null, vNow), isEmpty);
    });
  });
}
