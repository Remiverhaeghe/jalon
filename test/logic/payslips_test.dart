import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/payslips.dart';

PayslipFacts _slip(
  int pYear,
  int pMonth, {
  int? pBase = 250000,
  int? pRate = 210000,
  int pBonus = 0,
  int? pPrevAcquired,
  int? pPrevTaken,
  int? pPrevBalance,
  int? pCurAcquired,
  int? pCurTaken,
  int? pCurBalance,
}) => PayslipFacts(
  period: DateTime(pYear, pMonth),
  baseCents: pBase,
  rateTenThousandths: pRate,
  bonusCents: pBonus,
  leavePrevAcquired: pPrevAcquired,
  leavePrevTaken: pPrevTaken,
  leavePrevBalance: pPrevBalance,
  leaveCurAcquired: pCurAcquired,
  leaveCurTaken: pCurTaken,
  leaveCurBalance: pCurBalance,
);

Iterable<PayslipFindingKind> _kinds(List<PayslipFinding> pFindings) =>
    pFindings.map((pItem) => pItem.kind);

void main() {
  group('paie', () {
    test('une hausse du taux horaire est signalée avec son écart en centièmes de pour cent', () {
      final vFindings = analyzePayslips([
        _slip(2026, 3, pRate: 199657),
        _slip(2026, 4, pRate: 210000),
      ]);

      expect(vFindings.single.kind, PayslipFindingKind.rateRaise);
      expect(vFindings.single.value, 518);
    });

    test('une baisse du taux est signalée, un taux inchangé ne dit rien', () {
      expect(_kinds(analyzePayslips([_slip(2026, 3), _slip(2026, 4, pRate: 200000)])), [
        PayslipFindingKind.rateDrop,
      ]);
      expect(analyzePayslips([_slip(2026, 3), _slip(2026, 4)]), isEmpty);
    });

    test('à taux égal, une base plus faible est signalée comme moins d\'heures payées', () {
      final vFindings = analyzePayslips([_slip(2026, 3), _slip(2026, 4, pBase: 240000)]);

      expect(vFindings.single.kind, PayslipFindingKind.baseDrop);
    });

    test('une prime est notée, et un mois manquant empêche la comparaison', () {
      final vFindings = analyzePayslips([
        _slip(2025, 12, pBonus: 80000),
        _slip(2026, 2, pRate: 300000),
      ]);

      expect(_kinds(vFindings), [PayslipFindingKind.bonus]);
      expect(vFindings.single.value, 80000);
    });

    test('un salaire de base sous le minimum donné est signalé, sans minimum rien n\'est dit', () {
      final vSlips = [_slip(2026, 4, pBase: 200000)];

      expect(_kinds(analyzePayslips(vSlips, pMinimumBaseCents: 210000)), [
        PayslipFindingKind.belowMinimum,
      ]);
      expect(analyzePayslips(vSlips), isEmpty);
      expect(analyzePayslips(vSlips, pMinimumBaseCents: 200000), isEmpty);
    });
  });

  group('congés', () {
    test('un solde qui ne correspond pas à acquis moins pris est signalé', () {
      final vFindings = analyzePayslips([
        _slip(2026, 4, pCurAcquired: 2292, pCurTaken: 200, pCurBalance: 2092),
        _slip(2026, 5, pCurAcquired: 2500, pCurTaken: 200, pCurBalance: 2400),
      ]);

      expect(_kinds(vFindings), [PayslipFindingKind.leaveBalanceMismatch]);
      expect(vFindings.single.expected, 2300);
    });

    test('un mois d\'acquisition oublié est signalé avec l\'écart attendu', () {
      final vFindings = analyzePayslips([
        _slip(2026, 7, pCurAcquired: 208, pCurTaken: 0),
        _slip(2026, 8, pCurAcquired: 208, pCurTaken: 0),
        _slip(2026, 9, pCurAcquired: 417, pCurTaken: 0),
      ]);

      expect(_kinds(vFindings), [PayslipFindingKind.leaveAcquisitionGap]);
      expect(vFindings.single.period, DateTime(2026, 8));
      expect(vFindings.single.value, 0);
      expect(vFindings.single.expected, 208);
    });

    test('une acquisition normale, au centième près, ne dit rien', () {
      expect(
        analyzePayslips([
          _slip(2026, 7, pCurAcquired: 208),
          _slip(2026, 8, pCurAcquired: 417),
          _slip(2026, 9, pCurAcquired: 625),
        ]),
        isEmpty,
      );
    });

    test('des jours pris qui diminuent d\'un mois sur l\'autre sont signalés', () {
      final vFindings = analyzePayslips([
        _slip(2026, 7, pCurAcquired: 208, pCurTaken: 300),
        _slip(2026, 8, pCurAcquired: 417, pCurTaken: 100),
      ]);

      expect(_kinds(vFindings), [PayslipFindingKind.leaveTakenDecreased]);
    });

    test('en juin, le N du mois dernier devient N-1 et N repart d\'un mois acquis', () {
      expect(
        analyzePayslips([
          _slip(2026, 5, pCurAcquired: 2500),
          _slip(2026, 6, pPrevAcquired: 2500, pCurAcquired: 208),
        ]),
        isEmpty,
      );
      final vFindings = analyzePayslips([
        _slip(2026, 5, pCurAcquired: 2500),
        _slip(2026, 6, pPrevAcquired: 2300, pCurAcquired: 0),
      ]);

      expect(_kinds(vFindings), [
        PayslipFindingKind.leaveRolloverMismatch,
        PayslipFindingKind.leaveAcquisitionGap,
      ]);
    });

    test('des congés N-1 restants à l\'approche de la fin de période sont signalés', () {
      final vFindings = analyzePayslips([
        _slip(2026, 4, pPrevAcquired: 2700, pPrevTaken: 2200, pPrevBalance: 500),
      ]);

      expect(_kinds(vFindings), [PayslipFindingKind.leaveExpiring]);
      expect(vFindings.single.value, 500);
      expect(
        analyzePayslips([_slip(2026, 1, pPrevAcquired: 2700, pPrevTaken: 2200, pPrevBalance: 500)]),
        isEmpty,
      );
      expect(
        analyzePayslips([_slip(2026, 4, pPrevAcquired: 2700, pPrevTaken: 2700, pPrevBalance: 0)]),
        isEmpty,
      );
      expect(
        analyzePayslips([_slip(2026, 6, pPrevAcquired: 2500, pPrevTaken: 2000, pPrevBalance: 500)]),
        isEmpty,
      );
    });

    test('un droit annuel différent change l\'acquisition attendue', () {
      final vFindings = analyzePayslips([
        _slip(2026, 7, pCurAcquired: 217),
        _slip(2026, 8, pCurAcquired: 433),
      ], pAnnualLeaveCenti: 2600);

      expect(vFindings, isEmpty);
    });
  });

  group('Syntec', () {
    test('l\'ancienneté se compte au 1er mai : un jour à 5 ans, jusqu\'à quatre à 20 ans', () {
      final vEntry = DateTime(2022, 5, 30);

      expect(syntecSeniorityLeaveCenti(vEntry, 2026), 0);
      expect(syntecSeniorityLeaveCenti(vEntry, 2027), 0);
      expect(syntecSeniorityLeaveCenti(vEntry, 2028), 100);
      expect(syntecSeniorityLeaveCenti(DateTime(2016, 5, 1), 2026), 200);
      expect(syntecSeniorityLeaveCenti(DateTime(2011, 5, 1), 2026), 300);
      expect(syntecSeniorityLeaveCenti(DateTime(2006, 5, 1), 2026), 400);
      expect(syntecSeniorityLeaveCenti(DateTime(2001, 1, 1), 2026), 400);
    });
  });
}
