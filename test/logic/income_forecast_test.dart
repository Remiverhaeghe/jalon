import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/income_forecast.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/overdraft.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/logic/statement_accounts.dart';
import 'package:jalon/logic/statement_categories.dart';
import 'package:jalon/logic/statement_recurring.dart';

StatementLine _line(int pMonth, int pDay, String pLabel, int pCents) =>
    StatementLine(date: DateTime(2026, pMonth, pDay), label: pLabel, cents: pCents);

List<StatementLine> _salaries() => [
  _line(9, 28, 'VIR Salaire Test SA', 200000),
  _line(10, 28, 'VIR Salaire Test SA', 200000),
  _line(11, 27, 'VIR Salaire Test SA', 205000),
];

DetectedSubscription _payment(int pCents, int pDay) => DetectedSubscription(
  key: 'loyer',
  label: 'Loyer test',
  cents: pCents,
  period: BillingPeriod.monthly,
  count: 4,
  last: DateTime(2026, 11, pDay),
  next: DateTime(2026, 12, pDay),
  category: StatementCategory.housing,
);

void main() {
  group('detectIncomes', () {
    test('repère un salaire qui revient trois mois, avec son jour médian', () {
      final vFound = detectIncomes(_salaries());

      expect(vFound, hasLength(1));
      expect(vFound.first.cents, 200000);
      expect(vFound.first.day, 28);
      expect(vFound.first.count, 3);
      expect(vFound.first.last, DateTime(2026, 11, 27));
    });

    test('rien sans assez de mois, sans lignes, ni pour les dépenses', () {
      expect(detectIncomes(const []), isEmpty);
      expect(detectIncomes(_salaries().take(2)), isEmpty);
      expect(
        detectIncomes([
          _line(9, 5, 'PRLV Loyer Test', -50000),
          _line(10, 5, 'PRLV Loyer Test', -50000),
          _line(11, 5, 'PRLV Loyer Test', -50000),
        ]),
        isEmpty,
      );
    });

    test('un montant qui varie trop n\'est pas régulier', () {
      expect(
        detectIncomes([
          _line(9, 28, 'VIR Salaire Test SA', 200000),
          _line(10, 28, 'VIR Salaire Test SA', 90000),
          _line(11, 28, 'VIR Salaire Test SA', 400000),
        ]),
        isEmpty,
      );
    });

    test('classe du plus gros au plus petit et ignore les lignes anciennes', () {
      final vFound = detectIncomes([
        ..._salaries(),
        _line(9, 10, 'VIR CAF Test', 30000),
        _line(10, 10, 'VIR CAF Test', 30000),
        _line(11, 10, 'VIR CAF Test', 30000),
        _line(1, 10, 'VIR Paie Ancienne', 10000),
      ]);

      expect(vFound.map((pOne) => pOne.cents), [200000, 30000]);
    });
  });

  group('incomesUntil', () {
    test('attend la paie du 28 tant qu\'elle n\'est pas tombée', () {
      final vFound = detectIncomes(_salaries());
      final vExpected = incomesUntil(
        vFound,
        _salaries(),
        DateTime(2026, 12, 6),
        DateTime(2026, 12, 31),
      );

      expect(vExpected, hasLength(1));
      expect(vExpected.first.date, DateTime(2026, 12, 28));
    });

    test('plus rien si elle est déjà arrivée ou si son jour est passé', () {
      final vFound = detectIncomes(_salaries());
      final vLines = [..._salaries(), _line(12, 2, 'VIR Salaire Test SA', 200000)];

      expect(incomesUntil(vFound, vLines, DateTime(2026, 12, 6), DateTime(2026, 12, 31)), isEmpty);
      expect(
        incomesUntil(vFound, _salaries(), DateTime(2026, 12, 29), DateTime(2026, 12, 31)),
        isEmpty,
      );
    });

    test('le jour 31 est ramené au dernier jour d\'un mois plus court', () {
      const vIncome = DetectedIncome(
        key: 'x',
        label: 'x',
        cents: 100,
        day: 31,
        count: 3,
        last: DateTime(2026, 1, 31),
      );

      expect(vIncome.dateIn(DateTime(2026, 2)), DateTime(2026, 2, 28));
    });
  });

  group('découvert et courbe avec la paie', () {
    test('la paie du 28 évite un découvert causé par un loyer du 5', () {
      final vIncome = incomesUntil(
        detectIncomes(_salaries()),
        _salaries(),
        DateTime(2026, 12, 2),
        DateTime(2026, 12, 31),
      );
      final vPayments = [_payment(60000, 5)];

      expect(overdraftForecast(20000, vPayments).overdrawn, isTrue);
      final vWith = overdraftForecast(20000, vPayments, pIncomes: vIncome);
      expect(vWith.overdrawn, isTrue);
      expect(vWith.lowestCents, -40000);
      expect(overdraftForecast(70000, vPayments, pIncomes: vIncome).overdrawn, isFalse);
    });

    test('la courbe donne un point par jour, du jour jusqu\'à la fin du mois', () {
      final vIncome = incomesUntil(
        detectIncomes(_salaries()),
        _salaries(),
        DateTime(2026, 12, 2),
        DateTime(2026, 12, 31),
      );
      final vCurve = balanceCurve(
        100000,
        DateTime(2026, 12, 2),
        DateTime(2026, 12, 31),
        [_payment(60000, 5)],
        vIncome,
      );

      expect(vCurve, hasLength(30));
      expect(vCurve.first.cents, 100000);
      expect(vCurve[3].cents, 40000);
      expect(vCurve[26].cents, 240000);
      expect(vCurve.last.day, DateTime(2026, 12, 31));
    });

    test('la prévision du mois ajoute la paie qui reste à venir', () {
      final vForecast = monthForecast([
        ..._salaries(),
        _line(12, 3, 'CARTE Carrefour Test', -5000),
      ], DateTime(2026, 12, 6))!;

      expect(vForecast.expectedIncomeCents, 200000);
      expect(vForecast.projectedLeftCents, 195000);
    });
  });
}
