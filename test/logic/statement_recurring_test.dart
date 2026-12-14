import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/logic/statement_recurring.dart';

StatementLine _line(DateTime pDate, String pLabel, int pCents) =>
    StatementLine(date: pDate, label: pLabel, cents: pCents);

List<StatementLine> _monthly(String pLabel, int pCents, {int pCount = 4, int pDay = 5}) => [
  for (var vIndex = 0; vIndex < pCount; vIndex++)
    _line(DateTime(2026, 8 + vIndex, pDay), '$pLabel ${pDay}0${vIndex + 1}', pCents),
];

void main() {
  group('abonnements repérés', () {
    test('un paiement mensuel stable', () {
      final vFound = detectSubscriptions(_monthly('PRLV SEPA Streaming Test', -1349));

      expect(vFound.length, 1);
      expect(vFound.single.cents, 1349);
      expect(vFound.single.period, BillingPeriod.monthly);
      expect(vFound.single.count, 4);
      expect(vFound.single.next, DateTime(2026, 12, 5));
      expect(vFound.single.yearlyCents, 16188);
      expect(vFound.single.previousCents, isNull);
    });

    test('deux paiements ne suffisent pas au mois, mais au rythme annuel', () {
      final vTwoMonths = _monthly('Fibre Test', -2999, pCount: 2);
      final vYearly = [
        _line(DateTime(2025, 11, 20), 'Assurance habitation Test', -18000),
        _line(DateTime(2026, 11, 20), 'Assurance habitation Test', -18500),
      ];

      expect(detectSubscriptions(vTwoMonths), isEmpty);
      final vFound = detectSubscriptions(vYearly);
      expect(vFound.single.period, BillingPeriod.yearly);
      expect(vFound.single.previousCents, 18000);
      expect(vFound.single.next, DateTime(2027, 11, 20));
    });

    test('trimestriel', () {
      final vLines = [
        for (var vIndex = 0; vIndex < 3; vIndex++)
          _line(DateTime(2026, 2 + vIndex * 3, 10), 'Taxe test', -4000),
      ];

      expect(detectSubscriptions(vLines).single.period, BillingPeriod.quarterly);
    });

    test('un montant qui varie beaucoup n\'est pas un abonnement', () {
      final vLines = [
        _line(DateTime(2026, 9, 5), 'Restaurant Test', -2000),
        _line(DateTime(2026, 10, 5), 'Restaurant Test', -6000),
        _line(DateTime(2026, 11, 5), 'Restaurant Test', -3500),
      ];

      expect(detectSubscriptions(vLines), isEmpty);
    });

    test('courses, espèces et entrées sont écartées', () {
      final vLines = [
        ..._monthly('Carrefour Test', -4000),
        ..._monthly('Retrait DAB', -5000),
        ..._monthly('Salaire Entreprise', 210000),
      ];

      expect(detectSubscriptions(vLines), isEmpty);
    });

    test('un rythme irrégulier est écarté', () {
      final vLines = [
        _line(DateTime(2026, 9, 1), 'Abo test', -1000),
        _line(DateTime(2026, 9, 9), 'Abo test', -1000),
        _line(DateTime(2026, 11, 20), 'Abo test', -1000),
      ];

      expect(detectSubscriptions(vLines), isEmpty);
    });

    test('hausse de prix : l\'ancien montant est gardé', () {
      final vLines = [
        ..._monthly('Mobile Test', -1299, pCount: 3),
        _line(DateTime(2026, 11, 5), 'Mobile Test 1104', -1399),
      ];
      final vFound = detectSubscriptions(vLines).single;

      expect(vFound.cents, 1399);
      expect(vFound.previousCents, 1299);
    });

    test('fin de mois : le jour est ramené au dernier du mois', () {
      final vLines = [
        _line(DateTime(2026, 10, 31), 'Cloud test', -300),
        _line(DateTime(2026, 11, 30), 'Cloud test', -300),
        _line(DateTime(2026, 12, 31), 'Cloud test', -300),
      ];

      expect(detectSubscriptions(vLines).single.next, DateTime(2027, 1, 31));
    });

    test('deux paiements réguliers de montants différents chez un même commerçant', () {
      final vLines = [
        ..._monthly('Echeance pret Test', -90000),
        for (var vIndex = 0; vIndex < 4; vIndex++)
          _line(DateTime(2026, 8 + vIndex, 5), 'Echeance pret Test ${vIndex}A', -6000),
      ];
      final vFound = detectSubscriptions(vLines);

      expect(vFound.map((pFound) => pFound.cents).toSet(), {90000, 6000});
      expect(vFound.map((pFound) => pFound.id).toSet().length, 2);
    });

    test('tri par coût annuel et total', () {
      final vLines = [..._monthly('Petit Test', -500), ..._monthly('Gros Test', -3000)];
      final vFound = detectSubscriptions(vLines);

      expect(vFound.first.key, 'gros test');
      expect(subscriptionsYearlyCents(vFound), 36000 + 6000);
    });
  });
}
