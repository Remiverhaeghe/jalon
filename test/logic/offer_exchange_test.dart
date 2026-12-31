import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/offer_exchange.dart';

String _file(Map<String, Object?> pExtra) =>
    jsonEncode({'format': offerExchangeFormat, 'version': 1, ...pExtra});

void main() {
  test('une offre complète est reprise champ par champ', () {
    final vGuess = readOfferExchange(
      _file({
        'name': 'Société Exemple',
        'annualGross': 45000.5,
        'months': 13,
        'percent': 80,
        'benefitsMonthly': 120,
        'leaveDays': 27,
        'skills': ['Python', ' Docker ', ''],
      }),
    )!;

    expect(vGuess.name, 'Société Exemple');
    expect(vGuess.annualCents, 4500050);
    expect(vGuess.months, 13);
    expect(vGuess.percent, 80);
    expect(vGuess.benefitsCents, 12000);
    expect(vGuess.leaveDays, 27);
    expect(vGuess.skills, ['Python', 'Docker']);
  });

  test('les valeurs hors plage sont ignorées', () {
    final vGuess = readOfferExchange(
      _file({
        'annualGross': 12,
        'months': 14,
        'percent': 100,
        'benefitsMonthly': -5,
        'leaveDays': 3,
        'name': 'Seule',
      }),
    )!;

    expect(vGuess.annualCents, isNull);
    expect(vGuess.months, isNull);
    expect(vGuess.percent, isNull);
    expect(vGuess.benefitsCents, isNull);
    expect(vGuess.leaveDays, isNull);
    expect(vGuess.name, 'Seule');
  });

  test('un autre fichier, un JSON cassé ou un fichier vide ne sont pas une offre', () {
    expect(readOfferExchange('pas du json'), isNull);
    expect(readOfferExchange('[1, 2]'), isNull);
    expect(readOfferExchange(jsonEncode({'format': 'autre', 'annualGross': 45000})), isNull);
    expect(readOfferExchange(_file({})), isNull);
  });

  test('un nom trop long est coupé, les compétences sont limitées en nombre et en longueur', () {
    final vGuess = readOfferExchange(
      _file({
        'name': 'N' * 200,
        'skills': [for (var vAt = 0; vAt < 30; vAt++) 'S$vAt', 'x' * 40],
      }),
    )!;

    expect(vGuess.name!.length, offerExchangeMaxNameLength);
    expect(vGuess.skills.length, offerExchangeMaxSkills);
    expect(vGuess.skills.every((pOne) => pOne.length <= offerExchangeMaxSkillLength), isTrue);
  });
}
