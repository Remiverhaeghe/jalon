import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/convention_rights.dart';

RightsProfile cadre({int? months = 48, int coefficient = 170}) =>
    RightsProfile(isManager: true, coefficient: coefficient, seniorityMonths: months);
RightsProfile etam({int? months = 48, int coefficient = 300}) =>
    RightsProfile(isManager: false, coefficient: coefficient, seniorityMonths: months);

ConventionRight right(RightsProfile pProfile, RightKey pKey) =>
    syntecRights(pProfile).firstWhere((pRight) => pRight.key == pKey);

void main() {
  test(
    'période d\'essai : 2 mois pour les deux premiers coefficients ETAM, 3 pour les autres, 4 pour un cadre',
    () {
      expect(syntecTrialMonths(etam(coefficient: 240)), 2);
      expect(syntecTrialMonths(etam(coefficient: 250)), 2);
      expect(syntecTrialMonths(etam(coefficient: 275)), 3);
      expect(syntecTrialMonths(const RightsProfile(isManager: false)), 3);
      expect(syntecTrialMonths(cadre()), 4);
    },
  );

  test(
    'préavis : 3 mois pour un cadre, 2 ou 1 pour un ETAM selon l\'ancienneté et le coefficient',
    () {
      expect(syntecNoticeMonths(cadre(months: 3)), 3);
      expect(syntecNoticeMonths(etam(months: 23)), 1);
      expect(syntecNoticeMonths(etam(months: 24)), 2);
      expect(syntecNoticeMonths(etam(months: 1, coefficient: 400)), 2);
      expect(syntecNoticeMonths(const RightsProfile(isManager: false)), 1);
    },
  );

  test('un cadre au-delà de la loi sur le préavis, un ETAM de moins de 2 ans comme elle', () {
    expect(right(cadre(), RightKey.notice).verdict, RightVerdict.better);
    expect(right(etam(months: 12), RightKey.notice).verdict, RightVerdict.same);
    expect(right(etam(months: 3), RightKey.notice).verdict, RightVerdict.lawLink);
    expect(right(etam(months: null), RightKey.notice).law, isNull);
  });

  test('congés d\'ancienneté : 1, 2, 3 puis 4 jours à 5, 10, 15 et 20 ans', () {
    expect(
      [
        for (final y in [0, 4, 5, 9, 10, 14, 15, 19, 20, 30]) syntecSeniorityDays(y),
      ],
      [0, 0, 1, 1, 2, 2, 3, 3, 4, 4],
    );
    expect(syntecSeniorityDays(null), 0);
    expect(right(cadre(months: 130), RightKey.seniorityLeave).convention?.amount, 2);
  });

  test('maladie : rien sans un an, 90 jours pleins pour un cadre, deux paliers pour un ETAM', () {
    expect(syntecSickDays(cadre(months: 11)), (0, 0));
    expect(syntecSickDays(cadre(months: 12)), (90, 0));
    expect(syntecSickDays(etam(months: 12)), (30, 60));
    expect(syntecSickDays(etam(months: 60)), (30, 60));
    expect(syntecSickDays(etam(months: 61)), (60, 30));
    expect(syntecSickDays(const RightsProfile(isManager: true)), (0, 0));
    expect(right(cadre(), RightKey.sickPay).verdict, RightVerdict.better);
  });

  test('les primes : dix pour cent des congés payés, et rien de plus', () {
    final vBonus = right(cadre(), RightKey.vacationBonus);

    expect(vBonus.convention?.amount, 10);
    expect(vBonus.verdict, RightVerdict.lawNothing);
    expect(right(cadre(), RightKey.extraBonus).convention?.unit, RightUnit.none);
    expect(right(cadre(), RightKey.extraBonus).verdict, RightVerdict.same);
  });

  test('l\'indemnité de licenciement est meilleure que la loi pour un cadre seulement', () {
    expect(right(cadre(), RightKey.dismissalPay).verdict, RightVerdict.better);
    expect(right(cadre(), RightKey.dismissalPay).convention?.extra, 1);
    expect(right(etam(), RightKey.dismissalPay).verdict, RightVerdict.same);
    expect(right(etam(), RightKey.dismissalPay).convention?.extra, 0);
  });

  test('le forfait en jours ne concerne qu\'un cadre à partir du coefficient 150', () {
    expect(syntecRights(cadre(coefficient: 150)).any((r) => r.key == RightKey.daysPackage), isTrue);
    expect(
      syntecRights(cadre(coefficient: 130)).any((r) => r.key == RightKey.daysPackage),
      isFalse,
    );
    expect(syntecRights(etam()).any((r) => r.key == RightKey.daysPackage), isFalse);
  });

  test('chaque droit a un lien vers sa source officielle, et les liens sont sûrs', () {
    for (final vProfile in [cadre(), etam()]) {
      for (final vRight in syntecRights(vProfile)) {
        expect(isSourceUri(vRight.conventionUrl), isTrue, reason: vRight.key.name);
        if (vRight.lawUrl != null) {
          expect(isSourceUri(vRight.lawUrl!), isTrue, reason: vRight.key.name);
        }
      }
    }
  });

  test('seuls les sites officiels en https sont acceptés', () {
    expect(isSourceUri(Uri.parse('https://code.travail.gouv.fr/code-du-travail/l1234-1')), isTrue);
    expect(isSourceUri(Uri.parse('http://code.travail.gouv.fr/x')), isFalse);
    expect(isSourceUri(Uri.parse('https://exemple.fr/legifrance.gouv.fr')), isFalse);
    expect(isSourceUri(Uri.parse('https://code.travail.gouv.fr.exemple.fr/x')), isFalse);
  });

  test('le profil se lit sur la convention et le coefficient du bulletin', () {
    expect(syntecProfile('Syntec', '170', 50)?.isManager, isTrue);
    expect(syntecProfile('Syntec', '400', 50)?.isManager, isFalse);
    expect(syntecProfile('Syntec', '400', 50)?.seniorityYears, 4);
    expect(syntecProfile('Métallurgie', '170', 50), isNull);
    expect(syntecProfile('Syntec', '999', 50), isNull);
    expect(const RightsProfile(isManager: true).seniorityYears, isNull);
  });
}
