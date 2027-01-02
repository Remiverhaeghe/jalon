import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/logic/statement_months.dart';

StatementLine _line(int pMonth, int pDay) =>
    StatementLine(date: DateTime(2026, pMonth, pDay), label: 'Achat fictif', cents: -1000);

void main() {
  final vLines = [_line(3, 5), _line(1, 20), _line(1, 2), _line(4, 9)];

  test('les mois présents sont triés et sans doublon', () {
    expect(statementMonths(vLines), [DateTime(2026, 1), DateTime(2026, 3), DateTime(2026, 4)]);
    expect(statementMonths(const []), isEmpty);
  });

  test('la frise compte aussi les mois sans relevé', () {
    expect(monthsBetween(DateTime(2025, 11, 14), DateTime(2026, 2)), [
      DateTime(2025, 11),
      DateTime(2025, 12),
      DateTime(2026, 1),
      DateTime(2026, 2),
    ]);
  });

  test('les lignes des mois choisis, ou toutes sans choix valable', () {
    expect(linesOfMonths(vLines, {DateTime(2026, 1)}), hasLength(2));
    expect(linesOfMonths(vLines, {DateTime(2026, 1), DateTime(2026, 4)}), hasLength(3));
    expect(linesOfMonths(vLines, <DateTime>{}), hasLength(4));
    expect(linesOfMonths(vLines, {DateTime(2020, 1)}), hasLength(4));
  });
}
