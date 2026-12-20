import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/logic/statement_insights.dart';

StatementLine line(int pMonth, int pDay, String pLabel, int pCents) =>
    StatementLine(date: DateTime(2026, pMonth, pDay), label: pLabel, cents: pCents);

void main() {
  test('part gardée, charges qui reviennent et plus grosses dépenses du dernier mois', () {
    final vLines = [
      for (var vMonth = 8; vMonth <= 11; vMonth++) ...[
        line(vMonth, 1, 'VIR Salaire Test', 200000),
        line(vMonth, 5, 'PRLV SEPA Streaming Test', -1349),
        line(vMonth, 10, 'CARTE Carrefour Test', -(40 + vMonth) * 100),
      ],
      line(11, 20, 'CARTE Mobilier Test', -50000),
    ];

    final vInsights = buildStatementInsights(vLines)!;

    expect(vInsights.month, DateTime(2026, 11));
    expect(vInsights.keptPercent, 72);
    expect(vInsights.averageKeptPercent, 91);
    expect(vInsights.fixedMonthlyCents, 1349);
    expect(vInsights.fixedPercent, 1);
    expect(vInsights.biggest.first.cents, -50000);
    expect(vInsights.biggest, hasLength(3));
    expect(vInsights.isEmpty, isFalse);
  });

  test('sans revenu, ni part gardée ni poids des charges ; sans ligne, rien', () {
    final vInsights = buildStatementInsights([line(11, 3, 'CARTE Carrefour Test', -4000)])!;

    expect(vInsights.keptPercent, isNull);
    expect(vInsights.averageKeptPercent, isNull);
    expect(vInsights.fixedPercent, isNull);
    expect(vInsights.biggest, hasLength(1));
    expect(buildStatementInsights(const []), isNull);
  });

  test('un paiement très au-dessus de l\'habitude du commerçant est signalé', () {
    final vFound = unusualCharges([
      line(8, 3, 'CARTE Garage Test', -3000),
      line(9, 3, 'CARTE Garage Test', -3100),
      line(10, 3, 'CARTE Garage Test', -12000),
      line(10, 4, 'CARTE Boulangerie Test', -500),
      line(11, 4, 'CARTE Boulangerie Test', -1500),
      line(11, 5, 'CARTE Rare Test', -90000),
      line(11, 6, 'VIR Salaire Test', 250000),
    ]);

    expect(vFound, hasLength(1));
    expect(vFound.single.cents, 12000);
    expect(vFound.single.usualCents, 3100);
  });

  test('l\'écart avec le même mois de l\'an dernier ne garde que les familles qui bougent', () {
    StatementLine at(int pYear, int pMonth, String pLabel, int pCents) =>
        StatementLine(date: DateTime(pYear, pMonth, 5), label: pLabel, cents: pCents);
    final vChanges = yearChanges([
      at(2025, 11, 'CARTE Carrefour Test', -30000),
      at(2026, 11, 'CARTE Carrefour Test', -45000),
      at(2025, 11, 'CARTE Pharmacie Test', -2000),
      at(2026, 11, 'CARTE Pharmacie Test', -2500),
      at(2026, 11, 'CARTE Nouveau Test', -9000),
    ], DateTime(2026, 11));

    expect(vChanges, hasLength(1));
    expect(vChanges.single.nowCents, 45000);
    expect(vChanges.single.beforeCents, 30000);
    expect(vChanges.single.deltaCents, 15000);
  });
}
