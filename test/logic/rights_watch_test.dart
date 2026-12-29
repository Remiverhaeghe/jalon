import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/convention_rights.dart';
import 'package:jalon/logic/paper_reminders.dart';
import 'package:jalon/logic/payslip_job.dart';
import 'package:jalon/logic/payslips.dart';
import 'package:jalon/logic/rights_watch.dart';

PayslipFacts slip(int? pAcquired) =>
    PayslipFacts(period: DateTime(2026, 11), leavePrevAcquired: pAcquired);

void main() {
  final vNow = DateTime(2026, 12, 29);

  group('nextRightStep', () {
    test('trouve le palier des cinq ans dans les quatre-vingt-dix jours', () {
      final vStep = nextRightStep(DateTime(2021, 2, 10), true, DateTime(2026, 1, 20));

      expect(vStep?.years, 5);
      expect(vStep?.at, DateTime(2026, 2, 10));
    });

    test('rien sans date d\'entrée ni palier proche', () {
      expect(nextRightStep(null, true, vNow), isNull);
      expect(nextRightStep(DateTime(2023, 6, 1), true, vNow), isNull);
    });

    test('les deux ans ne comptent que pour un ETAM', () {
      final vEntered = DateTime(2025, 1, 15);

      expect(nextRightStep(vEntered, true, vNow), isNull);
      expect(nextRightStep(vEntered, false, vNow)?.years, 2);
    });

    test('un palier du jour même compte, un palier passé non', () {
      expect(nextRightStep(DateTime(2021, 12, 29), true, vNow)?.years, 5);
      expect(nextRightStep(DateTime(2021, 12, 28), true, vNow), isNull);
    });
  });

  group('leaveBelowMinimum', () {
    const vProfile = RightsProfile(isManager: true, coefficient: 170, seniorityMonths: 40);

    test('signale 22 jours acquis', () {
      expect(leaveBelowMinimum(vProfile, slip(2200)), isTrue);
    });

    test('25 jours ou plus : rien', () {
      expect(leaveBelowMinimum(vProfile, slip(2500)), isFalse);
      expect(leaveBelowMinimum(vProfile, slip(3000)), isFalse);
    });

    test('rien sans profil, sans valeur, à zéro ou avec moins de deux ans', () {
      expect(leaveBelowMinimum(null, slip(2200)), isFalse);
      expect(leaveBelowMinimum(vProfile, slip(null)), isFalse);
      expect(leaveBelowMinimum(vProfile, null), isFalse);
      expect(leaveBelowMinimum(vProfile, slip(0)), isFalse);
      expect(
        leaveBelowMinimum(
          const RightsProfile(isManager: true, coefficient: 170, seniorityMonths: 10),
          slip(2200),
        ),
        isFalse,
      );
    });
  });

  group('rightStepReminders', () {
    JobFacts job(String? pConvention) => JobFacts(
      asOf: DateTime(2026, 11),
      convention: pConvention,
      coefficient: '170',
      enteredOn: DateTime(2021, 2, 10),
    );

    test('sept jours avant puis le jour même', () {
      final vList = rightStepReminders(job('Syntec'), DateTime(2026, 1, 20));

      expect(vList.map((pOne) => pOne.at), [DateTime(2026, 2, 3, 9), DateTime(2026, 2, 10, 9)]);
      expect(vList.first.kind, PaperReminderKind.rightStep);
      expect(vList.first.years, 5);
    });

    test('un rappel déjà passé disparaît', () {
      expect(rightStepReminders(job('Syntec'), DateTime(2026, 2, 5)), hasLength(1));
    });

    test('rien hors Syntec, sans poste ou sans palier proche', () {
      expect(rightStepReminders(job('Autre'), DateTime(2026, 1, 20)), isEmpty);
      expect(rightStepReminders(null, DateTime(2026, 1, 20)), isEmpty);
      expect(rightStepReminders(job('Syntec'), DateTime(2026, 8, 1)), isEmpty);
    });
  });
}
