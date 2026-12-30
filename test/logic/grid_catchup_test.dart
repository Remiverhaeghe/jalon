import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/convention_minimum.dart';
import 'package:jalon/logic/grid_catchup.dart';
import 'package:jalon/logic/payslip_job.dart';
import 'package:jalon/logic/payslips.dart';

JobFacts _job({String? coefficient = '150', String? convention = 'Syntec'}) =>
    JobFacts(asOf: DateTime(2026), coefficient: coefficient, convention: convention);

PayslipFacts _slip(int pYear, int pMonth, int pBase, {int? activity, int bonus = 0, int? gross}) =>
    PayslipFacts(
      period: DateTime(pYear, pMonth),
      baseCents: pBase,
      activityPercent: activity,
      bonusCents: bonus,
      grossCents: gross,
    );

void main() {
  group('syntecLevelAt', () {
    test('la grille de 2025 depuis janvier 2025, celle de 2023-2024 avant', () {
      expect(syntecLevelAt('150', DateTime(2025))!.minimumCents, 327500);
      expect(syntecLevelAt('150', DateTime(2026, 6))!.minimumCents, 327500);
      expect(syntecLevelAt('150', DateTime(2024, 12))!.minimumCents, 320100);
      expect(syntecLevelAt('150', DateTime(2023))!.minimumCents, 320100);
      expect(syntecLevelAt('400', DateTime(2024, 5))!.minimumCents, 211100);
    });

    test('avant 2023 ou hors grille : inconnu', () {
      expect(syntecLevelAt('150', DateTime(2022, 12)), isNull);
      expect(syntecLevelAt('999', DateTime(2024)), isNull);
      expect(syntecLevelAt(null, DateTime(2024)), isNull);
    });

    test('chaque niveau de la grille actuelle a son ancien niveau', () {
      for (final vCoefficient in [240, 250, 275, 310, 355, 400, 450, 500]) {
        final vOld = syntecLevelAt('$vCoefficient', DateTime(2024))!;
        final vNew = syntecLevelAt('$vCoefficient', DateTime(2025))!;
        expect(vNew.minimumCents, greaterThan(vOld.minimumCents));
      }
      for (final vCoefficient in [95, 100, 105, 115, 130, 150, 170, 210, 270]) {
        final vOld = syntecLevelAt('$vCoefficient', DateTime(2024))!;
        final vNew = syntecLevelAt('$vCoefficient', DateTime(2025))!;
        expect(vNew.minimumCents, greaterThan(vOld.minimumCents));
      }
    });
  });

  group('gridCatchUp', () {
    test('le salaire a suivi la grille', () {
      final vResult = gridCatchUp(
        pJob: _job(),
        pSlips: [_slip(2024, 11, 300000), _slip(2026, 11, 310000)],
        pActivityPercent: 100,
      )!;

      expect(vResult.gridRisePermille, 23);
      expect(vResult.salaryRisePermille, 33);
      expect(vResult.behind, isFalse);
    });

    test('le salaire est resté derrière', () {
      final vResult = gridCatchUp(
        pJob: _job(),
        pSlips: [_slip(2024, 11, 300000), _slip(2026, 11, 302000)],
        pActivityPercent: 100,
      )!;

      expect(vResult.salaryRisePermille, 7);
      expect(vResult.behind, isTrue);
    });

    test('à temps partiel : ramené à temps plein, brut sans primes si pas de base', () {
      final vResult = gridCatchUp(
        pJob: _job(),
        pSlips: [
          _slip(2024, 11, 240000, activity: 80),
          PayslipFacts(
            period: DateTime(2026, 11),
            grossCents: 270000,
            bonusCents: 30000,
            activityPercent: 80,
          ),
        ],
        pActivityPercent: 100,
      )!;

      expect(vResult.salaryRisePermille, 0);
      expect(vResult.behind, isTrue);
    });

    test('hors Syntec, sans bulletins de part et d\'autre ou sans montant : rien', () {
      final vSlips = [_slip(2024, 11, 300000), _slip(2026, 11, 310000)];

      expect(gridCatchUp(pJob: null, pSlips: vSlips, pActivityPercent: 100), isNull);
      expect(
        gridCatchUp(
          pJob: _job(convention: 'Autre'),
          pSlips: vSlips,
          pActivityPercent: 100,
        ),
        isNull,
      );
      expect(
        gridCatchUp(
          pJob: _job(coefficient: '999'),
          pSlips: vSlips,
          pActivityPercent: 100,
        ),
        isNull,
      );
      expect(
        gridCatchUp(pJob: _job(), pSlips: [_slip(2026, 11, 310000)], pActivityPercent: 100),
        isNull,
      );
      expect(
        gridCatchUp(pJob: _job(), pSlips: [_slip(2024, 11, 300000)], pActivityPercent: 100),
        isNull,
      );
      expect(
        gridCatchUp(
          pJob: _job(),
          pSlips: [
            _slip(2022, 11, 300000),
            PayslipFacts(period: DateTime(2026, 11)),
          ],
          pActivityPercent: 100,
        ),
        isNull,
      );
    });
  });
}
