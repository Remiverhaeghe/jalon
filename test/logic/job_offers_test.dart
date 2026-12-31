import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/job_offers.dart';

void main() {
  test('une offre complète fait l\'aller-retour', () {
    const vOffer = JobOffer(
      id: 'a',
      name: 'Société A',
      annualCents: 4200000,
      months: 13,
      percent: 80,
      benefitsCents: 8000,
      leaveDays: 27,
      skills: ['Python', 'Docker'],
    );

    final vBack = JobOffer.fromJson(vOffer.toJson())!;

    expect(vBack.name, 'Société A');
    expect(vBack.annualCents, 4200000);
    expect(vBack.months, 13);
    expect(vBack.percent, 80);
    expect(vBack.benefitsCents, 8000);
    expect(vBack.leaveDays, 27);
    expect(vBack.skills, ['Python', 'Docker']);
  });

  test('les valeurs absentes ou absurdes reprennent leur défaut', () {
    final vOffer = JobOffer.fromJson({
      'id': 'b',
      'name': 'B',
      'annual': 100,
      'months': 14,
      'percent': 5,
      'benefits': -1,
      'leave': 0,
    })!;

    expect(vOffer.months, 12);
    expect(vOffer.percent, 100);
    expect(vOffer.benefitsCents, 0);
    expect(vOffer.leaveDays, isNull);
    expect(vOffer.skills, isEmpty);
    const vPlain = JobOffer(id: 'c', name: 'C', annualCents: 1);
    expect(JobOffer.fromJson(vPlain.toJson())!.leaveDays, isNull);
  });

  test('une offre sans identifiant, sans nom ou sans montant ne se lit pas', () {
    expect(JobOffer.fromJson('x'), isNull);
    expect(JobOffer.fromJson({'name': 'A', 'annual': 1}), isNull);
    expect(JobOffer.fromJson({'id': 'a', 'annual': 1}), isNull);
    expect(JobOffer.fromJson({'id': 'a', 'name': 'A', 'annual': 0}), isNull);
    expect(offersFromJson('x'), isEmpty);
  });

  test('poser, remplacer et retirer une offre', () {
    const vA = JobOffer(id: 'a', name: 'A', annualCents: 100);
    const vB = JobOffer(id: 'b', name: 'B', annualCents: 200);
    const vA2 = JobOffer(id: 'a', name: 'A bis', annualCents: 300);

    final vList = withOffer(withOffer([], vA), vB);
    expect(vList.map((pOne) => pOne.id), ['a', 'b']);
    final vReplaced = withOffer(vList, vA2);
    expect(vReplaced.map((pOne) => pOne.name), ['B', 'A bis']);
    expect(withoutOffer(vReplaced, 'b').single.id, 'a');
    expect(offersFromJson(offersToJson(vReplaced)), hasLength(2));
  });
}
