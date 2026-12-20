import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/key_figures.dart';
import 'package:jalon/logic/statement_indicators.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/logic/statement_insights.dart';

StatementInsights _insights({int? kept, int? fixed, int unusual = 0}) => StatementInsights(
  month: DateTime(2026, 11),
  keptPercent: kept,
  averageKeptPercent: null,
  fixedMonthlyCents: 0,
  fixedPercent: fixed,
  biggest: const [],
  unusual: [
    for (var vAt = 0; vAt < unusual; vAt++)
      UnusualCharge(
        line: StatementLine(date: DateTime(2026, 11, 5), label: 'Test $vAt', cents: -9000),
        usualCents: 1000,
      ),
  ],
);

void main() {
  test('sans donnée, aucun indicateur', () {
    expect(statementIndicators(null, null), isEmpty);
  });

  test('part gardée : bon à 10 % et plus, à surveiller de 0 à 9, mauvais en dessous', () {
    IndicatorLevel level(int pKept) =>
        statementIndicators(null, _insights(kept: pKept)).first.level;

    expect(level(10), IndicatorLevel.good);
    expect(level(0), IndicatorLevel.warn);
    expect(level(-1), IndicatorLevel.bad);
  });

  test('charges fixes : bon sous 50 %, à surveiller jusqu\'à 69, mauvais ensuite', () {
    IndicatorLevel level(int pFixed) => statementIndicators(
      null,
      _insights(fixed: pFixed),
    ).firstWhere((pItem) => pItem.kind == IndicatorKind.fixed).level;

    expect(level(49), IndicatorLevel.good);
    expect(level(60), IndicatorLevel.warn);
    expect(level(70), IndicatorLevel.bad);
  });

  test('solde de la période : bon à zéro ou plus, mauvais en négatif', () {
    final vGood = StatementFigures(
      first: DateTime(2026, 11),
      last: DateTime(2026, 11, 30),
      income: 100,
      spending: 100,
    );
    final vBad = StatementFigures(
      first: DateTime(2026, 11),
      last: DateTime(2026, 11, 30),
      income: 100,
      spending: 150,
    );

    expect(statementIndicators(vGood, null).single.level, IndicatorLevel.good);
    expect(statementIndicators(vBad, null).single.level, IndicatorLevel.bad);
    expect(statementIndicators(vBad, null).single.value, -50);
  });

  test('paiements inhabituels : bon à zéro, à surveiller à un ou deux, mauvais à trois', () {
    IndicatorLevel level(int pCount) => statementIndicators(
      null,
      _insights(unusual: pCount),
    ).firstWhere((pItem) => pItem.kind == IndicatorKind.unusual).level;

    expect(level(0), IndicatorLevel.good);
    expect(level(2), IndicatorLevel.warn);
    expect(level(3), IndicatorLevel.bad);
  });
}
