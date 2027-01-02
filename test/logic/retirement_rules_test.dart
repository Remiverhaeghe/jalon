import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/retirement_rules.dart';

void main() {
  test('la règle suit la génération', () {
    expect(retirementRuleFor(DateTime(1962, 5, 1)), isNull);
    expect(retirementRuleFor(DateTime(1963, 5, 1))!.quarters, 170);
    expect(retirementRuleFor(DateTime(1965, 3, 31))!.ageMonths, 753);
    expect(retirementRuleFor(DateTime(1965, 4, 1))!.ageMonths, 756);
    expect(retirementRuleFor(DateTime(1965, 4, 1))!.quarters, 171);
    expect(retirementRuleFor(DateTime(1966, 1, 1))!.ageMonths, 759);
    expect(retirementRuleFor(DateTime(1967, 1, 1))!.ageMonths, 762);
    expect(retirementRuleFor(DateTime(1968, 1, 1))!.ageMonths, 765);
    expect(retirementRuleFor(DateTime(1969, 1, 1))!.ageMonths, 768);
    expect(retirementRuleFor(DateTime(1990, 1, 1))!.quarters, 172);
  });

  test('l\'âge se lit en années et en mois', () {
    final vRule = retirementRuleFor(DateTime(1966, 1, 1))!;

    expect(vRule.ageYears, 63);
    expect(vRule.ageRestMonths, 3);
  });

  test('la date de départ et celle de la demande', () {
    final vRule = retirementRuleFor(DateTime(1990, 5, 20))!;
    final vDeparture = legalDepartureDate(DateTime(1990, 5, 20), vRule);

    expect(vDeparture, DateTime(2054, 5, 20));
    expect(retirementRequestFrom(vDeparture), DateTime(2053, 11, 20));
  });

  test('les trimestres au départ, le feu et la pension à 67 ans', () {
    final vGood = quartersOutlook(have: 150, need: 172, yearsLeft: 10);
    final vWatch = quartersOutlook(have: 120, need: 172, yearsLeft: 11);
    final vBad = quartersOutlook(have: 100, need: 172, yearsLeft: 10);

    expect(vGood.light, QuartersLight.good);
    expect(vGood.missing, 0);
    expect(vWatch.missing, 8);
    expect(vWatch.light, QuartersLight.watch);
    expect(vBad.missing, 32);
    expect(vBad.light, QuartersLight.bad);
    expect(decoteBp(4), 500);
    expect(decoteBp(32), 2500);
    expect(pensionAtFullRate(90000, 4), 94737);
    expect(pensionAtFullRate(90000, 0), 90000);
  });
}
