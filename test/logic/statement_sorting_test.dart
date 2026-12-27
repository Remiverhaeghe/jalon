import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/logic/statement_categories.dart';
import 'package:jalon/logic/statement_sorting.dart';

StatementLine _line(String pLabel, int pCents, {int pDay = 5}) =>
    StatementLine(date: DateTime(2026, 11, pDay), label: pLabel, cents: pCents);

void main() {
  test('les gros commerçants sans famille ressortent, du plus lourd au plus léger', () {
    final vFound = linesToSort([
      _line('Xylo Qwerty', -30000),
      _line('Plokt Zumba', -9000),
      _line('Plokt Zumba', -9000, pDay: 12),
      _line('Carrefour', -20000),
      _line('Petit achat fictif', -800),
    ]);

    expect(vFound.map((pCandidate) => pCandidate.label), ['Xylo Qwerty', 'Plokt Zumba']);
    expect(vFound.last.count, 2);
    expect(vFound.last.totalCents, 18000);
  });

  test('un virement non tranché ressort, un virement rangé non', () {
    final vLines = [_line('VIR COMPTE B FICTIF', -80000), _line('VIR LIVRET A', -10000)];

    expect(linesToSort(vLines).map((pCandidate) => pCandidate.key), ['compte fictif']);
    expect(
      linesToSort(
        vLines,
        pOverrides: {'compte fictif': StatementCategory.transfer},
      ),
      isEmpty,
    );
  });

  test('le nombre de commerçants est limité', () {
    final vFound = linesToSort([
      for (var vAt = 0; vAt < 8; vAt++) _line('Zq${'x' * vAt} Wrfl', -10000 - vAt * 100),
    ], pTake: 3);

    expect(vFound, hasLength(3));
  });
}
