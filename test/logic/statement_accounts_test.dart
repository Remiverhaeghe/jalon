import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/logic/statement_accounts.dart';

StatementLine line(int pMonth, int pDay, String pLabel, int pCents) =>
    StatementLine(date: DateTime(2026, pMonth, pDay), label: pLabel, cents: pCents);

void main() {
  test('une synthèse par compte, au dernier mois de chaque compte, classée par nom', () {
    final vSummaries = accountSummaries({
      'SG · Courant': [
        line(10, 1, 'VIR Salaire Test', 200000),
        line(11, 1, 'VIR Salaire Test', 200000),
        line(11, 5, 'CARTE Carrefour Test', -50000),
      ],
      'CIC · Joint': [line(9, 2, 'CARTE Carrefour Test', -3000)],
      'Vide': const [],
    });

    expect(vSummaries.map((pS) => pS.name), ['CIC · Joint', 'SG · Courant']);
    expect(vSummaries.last.month, DateTime(2026, 11));
    expect(vSummaries.last.leftCents, 150000);
    expect(vSummaries.last.keptPercent, 75);
    expect(vSummaries.first.keptPercent, isNull);
  });

  test('la prévision de fin de mois retire les paiements qui reviennent encore', () {
    final vForecast = monthForecast([
      line(9, 20, 'PRLV SEPA Salle de sport Test', -3000),
      line(10, 20, 'PRLV SEPA Salle de sport Test', -3000),
      line(11, 20, 'PRLV SEPA Salle de sport Test', -3000),
      line(12, 1, 'VIR Salaire Test', 200000),
      line(12, 3, 'CARTE Carrefour Test', -5000),
    ], DateTime(2026, 12, 6))!;

    expect(vForecast.incomeCents, 200000);
    expect(vForecast.spentCents, 5000);
    expect(vForecast.upcomingCents, 3000);
    expect(vForecast.upcomingCount, 1);
    expect(vForecast.daysLeft, 25);
    expect(vForecast.projectedLeftCents, 192000);
  });

  test('pas de prévision sans opération du mois, ni le dernier jour du mois', () {
    final vLines = [line(11, 1, 'VIR Salaire Test', 200000)];

    expect(monthForecast(vLines, DateTime(2026, 12, 6)), isNull);
    expect(monthForecast([line(12, 1, 'VIR Salaire Test', 1)], DateTime(2026, 12, 31)), isNull);
  });

  test('la variation du compte compte tous les mois lus', () {
    final vSummaries = accountSummaries({
      'SG': [
        line(10, 1, 'VIR Salaire Test', 200000),
        line(10, 5, 'CARTE Carrefour Test', -50000),
        line(11, 1, 'VIR Salaire Test', 200000),
        line(11, 5, 'CARTE Carrefour Test', -80000),
      ],
    });

    expect(vSummaries.single.periodNetCents, 270000);
    expect(vSummaries.single.monthCount, 2);
  });

  test('l\'année se prévoit au rythme des mois complets, au moins deux', () {
    final vLines = [
      for (var vMonth = 1; vMonth <= 3; vMonth++) ...[
        line(vMonth, 1, 'VIR Salaire Test', 200000),
        line(vMonth, 5, 'CARTE Carrefour Test', -100000),
      ],
    ];

    final vForecast = yearForecast(vLines, DateTime(2026, 4, 10))!;

    expect(vForecast.monthsRead, 3);
    expect(vForecast.spentSoFarCents, 300000);
    expect(vForecast.projectedSpentCents, 1200000);
    expect(vForecast.projectedIncomeCents, 2400000);
    expect(vForecast.projectedLeftCents, 1200000);
    expect(yearForecast(vLines, DateTime(2026, 2, 10)), isNull);
  });
}
