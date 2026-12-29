import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/convention_rights.dart';
import 'package:jalon/logic/convention_rights_job.dart';
import 'package:jalon/logic/convention_rights_metal.dart';
import 'package:jalon/logic/payslip_job.dart';

ConventionRight find(List<ConventionRight> pList, RightKey pKey) =>
    pList.firstWhere((pRight) => pRight.key == pKey);

void main() {
  test('la convention se reconnaît à son nom ou à son numéro', () {
    expect(isMetallurgy('Métallurgie'), isTrue);
    expect(isMetallurgy('CCN de la metallurgie IDCC 3248'), isTrue);
    expect(isMetallurgy('3248'), isTrue);
    expect(isMetallurgy('Syntec'), isFalse);
    expect(isMetallurgy(null), isFalse);
  });

  test('le groupe se lit sur le coefficient ou sur l\'emploi', () {
    expect(metallurgyGroup('d', null), 'D');
    expect(metallurgyGroup('Groupe F', null), 'F');
    expect(metallurgyGroup(null, 'Technicien groupe C'), 'C');
    expect(metallurgyGroup('170', 'Ingénieur'), isNull);
    expect(metallurgyGroup(null, null), isNull);
  });

  test('essai, maladie et préavis suivent le groupe et l\'ancienneté', () {
    expect(['A', 'B', 'C', 'D', 'E', 'F', 'I'].map(metallurgyTrialMonths), [2, 2, 2, 3, 3, 4, 4]);
    expect([0, 11, 12, 59, 60, 119, 120, 179, 180].map(metallurgySickDays), [
      0,
      0,
      90,
      90,
      120,
      120,
      150,
      150,
      180,
    ]);
    expect(metallurgyNotice('B', 23), (1, false));
    expect(metallurgyNotice('B', 24), (2, false));
    expect(metallurgyNotice('E', 36), (3, false));
    expect(metallurgyNotice('E', 30), (2, false));
    expect(metallurgyNotice('G', 23), (1, false));
    expect(metallurgyNotice('G', 30), (2, false));
    expect(metallurgyNotice('G', 60), (3, true));
  });

  test('un groupe D a des valeurs, un cadre a des minimums', () {
    final vTechnician = metallurgyRights('D', 70);
    expect(find(vTechnician, RightKey.sickPay).convention?.amount, 120);
    expect(find(vTechnician, RightKey.trialPeriod).convention?.amount, 3);
    expect(find(vTechnician, RightKey.notice).convention?.amount, 2);
    expect(find(vTechnician, RightKey.dismissalPay).verdict, RightVerdict.same);

    final vManager = metallurgyRights('G', 70);
    expect(find(vManager, RightKey.sickPay).convention, isNull);
    expect(find(vManager, RightKey.trialPeriod).convention?.amount, 4);
    expect(find(vManager, RightKey.notice).convention?.extra, 1);
    expect(find(vManager, RightKey.dismissalPay).verdict, RightVerdict.lawLink);
    expect(find(metallurgyRights('A', null), RightKey.notice).convention, isNull);
  });

  test('tous les liens vont vers un texte officiel', () {
    for (final vRight in metallurgyRights('C', 30)) {
      expect(isSourceUri(vRight.conventionUrl), isTrue);
      if (vRight.lawUrl != null) {
        expect(isSourceUri(vRight.lawUrl!), isTrue);
      }
    }
  });

  group('rightsForJob', () {
    JobFacts job(String? pConvention, String? pCoefficient, [String? pPosition]) => JobFacts(
      asOf: DateTime(2026, 11),
      convention: pConvention,
      coefficient: pCoefficient,
      position: pPosition,
      enteredOn: DateTime(2020, 1, 1),
    );
    final vNow = DateTime(2026, 12, 29);

    test('Syntec, Métallurgie, ou rien', () {
      expect(rightsForJob(job('Syntec', '170'), vNow), isNotNull);
      expect(rightsForJob(job('Métallurgie', 'D'), vNow), isNotNull);
      expect(rightsForJob(job('Métallurgie', '170'), vNow), isNull);
      expect(rightsForJob(job('Bâtiment', 'D'), vNow), isNull);
    });
  });
}
