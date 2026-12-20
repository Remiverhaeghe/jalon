import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/logic/statement_advice.dart';
import 'package:jalon/logic/statement_categories.dart';

StatementLine line(int pMonth, int pDay, String pLabel, int pCents) =>
    StatementLine(date: DateTime(2026, pMonth, pDay), label: pLabel, cents: pCents);

Set<AdviceKind> kinds(List<StatementLine> pLines) =>
    buildAdvice(pLines).map((pAdvice) => pAdvice.kind).toSet();

void main() {
  test('sans ligne, aucune piste', () {
    expect(buildAdvice(const []), isEmpty);
  });

  test('des dépenses au-dessus des entrées sont signalées avec l\'écart mensuel', () {
    final vAdvice = buildAdvice([
      line(10, 1, 'VIR Salaire Demo', 100000),
      line(10, 5, 'CARTE Restaurant Demo', -130000),
    ]).firstWhere((pAdvice) => pAdvice.kind == AdviceKind.overspend);

    expect(vAdvice.first, 30000);
    expect(vAdvice.second, 100000);
  });

  test('une marge mince est signalée, une marge confortable non', () {
    final vThin = buildAdvice([
      line(10, 1, 'VIR Salaire Demo', 100000),
      line(10, 5, 'CARTE Restaurant Demo', -95000),
    ]).firstWhere((pAdvice) => pAdvice.kind == AdviceKind.thinMargin);

    expect(vThin.first, 5);
    expect(vThin.second, 5000);
    expect(
      kinds([
        line(10, 1, 'VIR Salaire Demo', 100000),
        line(10, 5, 'CARTE Restaurant Demo', -40000),
      ]),
      isNot(contains(AdviceKind.thinMargin)),
    );
  });

  test('les chiffres sont des moyennes par mois sur les mois couverts', () {
    final vAdvice = buildAdvice([
      line(9, 1, 'VIR Salaire Demo', 100000),
      line(10, 1, 'VIR Salaire Demo', 100000),
      line(9, 5, 'CARTE Restaurant Demo', -150000),
      line(10, 5, 'CARTE Restaurant Demo', -150000),
    ]).firstWhere((pAdvice) => pAdvice.kind == AdviceKind.overspend);

    expect(vAdvice.first, 50000);
  });

  test('les frais bancaires et les espèces sont signalés', () {
    final vKinds = kinds([
      line(10, 1, 'VIR Salaire Demo', 200000),
      line(10, 2, 'FRAIS TENUE DE COMPTE', -1500),
      line(10, 3, 'RETRAIT DAB', -30000),
      line(10, 4, 'CARTE Restaurant Demo', -40000),
    ]);

    expect(vKinds, containsAll([AdviceKind.fees, AdviceKind.cashHigh]));
  });

  test('une famille qui pèse plus de 30 % est citée, pas le logement', () {
    final vLines = [
      line(10, 1, 'VIR Salaire Demo', 300000),
      line(10, 2, 'PRLV Loyer Demo', -100000),
      line(10, 3, 'CARTE Carrefour Demo', -60000),
      line(10, 4, 'CARTE Cinema Demo', -5000),
    ];

    final vTop = buildAdvice(
      vLines,
    ).firstWhere((pAdvice) => pAdvice.kind == AdviceKind.topCategory);

    expect(vTop.category, StatementCategory.groceries);
    expect(vTop.second, 60000);
  });

  test('beaucoup de paiements qui reviennent sont signalés', () {
    final vLines = <StatementLine>[line(9, 1, 'VIR Salaire Demo', 500000)];
    for (var vMonth = 8; vMonth <= 11; vMonth++) {
      for (final vName in ['Alpha', 'Bravo', 'Charlie', 'Delta', 'Echo']) {
        vLines.add(line(vMonth, 5, 'PRLV SEPA $vName Service', -1000));
      }
    }

    final vAdvice = buildAdvice(
      vLines,
    ).firstWhere((pAdvice) => pAdvice.kind == AdviceKind.manyRecurring);

    expect(vAdvice.first, 5);
    expect(vAdvice.second, 5 * 1000 * 12);
  });

  group('trois mois de déficit', () {
    StatementLine line(int pMonth, int pCents) =>
        StatementLine(date: DateTime(2026, pMonth, 10), label: 'Ligne fictive', cents: pCents);

    test('trois mois de suite en négatif donnent la piste, avec le total', () {
      final vLines = [
        line(8, 3000000),
        line(9, -10000),
        line(10, -20000),
        line(11, -30000),
      ];

      expect(lastDeficitStreak(vLines), 60000);
      expect(
        buildAdvice(vLines).map((pAdvice) => pAdvice.kind),
        contains(AdviceKind.decliningMonths),
      );
    });

    test('un mois positif, un mois manquant ou deux mois seulement : rien', () {
      expect(lastDeficitStreak([line(9, -1), line(10, 5), line(11, -1)]), isNull);
      expect(lastDeficitStreak([line(8, -1), line(10, -1), line(11, -1)]), isNull);
      expect(lastDeficitStreak([line(10, -1), line(11, -1)]), isNull);
    });
  });
}
