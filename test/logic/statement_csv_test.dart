import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/logic/statement_csv.dart';

void main() {
  test('le CSV trie par date, garde le signe et protège les cellules', () {
    final vCsv = exportStatementCsv([
      StatementLine(date: DateTime(2026, 3, 5), label: 'Salaire', cents: 150000),
      StatementLine(date: DateTime(2026, 3, 2), label: 'Loyer; mars', cents: -65050),
      StatementLine(date: DateTime(2026, 3, 3), label: '-Remb', cents: -5),
    ]);

    expect(
      vCsv,
      'date;libelle;montant\n'
      '2026-03-02;"Loyer; mars";-650,50\n'
      "2026-03-03;'-Remb;-0,05\n"
      '2026-03-05;Salaire;1500,00\n',
    );
  });

  test('sans ligne, seul l\'en-tête reste', () {
    expect(exportStatementCsv(const []), 'date;libelle;montant\n');
  });
}
