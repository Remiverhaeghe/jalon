import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/logic/statement_check.dart';

StatementLine _line(int pMonth, int pDay, {String label = 'Test', int cents = -1000, int year = 2026}) =>
    StatementLine(date: DateTime(year, pMonth, pDay), label: label, cents: cents);

void main() {
  test('moins de deux lignes : rien à contrôler', () {
    expect(checkStatements(const []), isNull);
    expect(checkStatements([_line(1, 1)]), isNull);
  });

  test('des mois qui se suivent sans répétition : tout est bon', () {
    final vCheck = checkStatements([_line(1, 5), _line(2, 5), _line(3, 5)])!;

    expect(vCheck.ok, isTrue);
    expect(vCheck.missingMonths, isEmpty);
  });

  test('une ligne identique le même jour compte comme doublon, une autre date non', () {
    final vCheck = checkStatements([_line(1, 5), _line(1, 5), _line(1, 5), _line(1, 6)])!;

    expect(vCheck.duplicates, 2);
    expect(vCheck.ok, isFalse);
  });

  test('un trou entre deux mois, y compris au passage d\'une année, est signalé', () {
    final vCheck = checkStatements([
      _line(11, 5, year: 2025),
      _line(2, 5),
    ])!;

    expect(vCheck.missingMonths, [DateTime(2025, 12), DateTime(2026, 1)]);
  });
}
