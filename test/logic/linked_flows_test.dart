import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/linked_flows.dart';
import 'package:jalon/logic/statement.dart';

StatementLine _line(int pMonth, int pDay, String pLabel, int pCents) =>
    StatementLine(date: DateTime(2026, pMonth, pDay), label: pLabel, cents: pCents);

void main() {
  final vLines = [
    _line(11, 28, 'VIR SALAIRE ENTREPRISE TEST', 187234),
    _line(11, 5, 'CARTE SUPERMARCHE TEST', -4500),
    _line(12, 2, 'VIR LOYER LOCATAIRE TEST', 65000),
    _line(12, 15, 'PRELEVEMENT DGFIP', -21500),
    _line(10, 30, 'VIR SALAIRE ENTREPRISE TEST', 180000),
  ];

  test('le salaire se retrouve dans le mois du bulletin', () {
    final vFlow = findSalary(vLines, DateTime(2026, 11))!;

    expect(vFlow.cents, 187234);
    expect(vFlow.date, DateTime(2026, 11, 28));
  });

  test('un virement du mois suivant compte aussi, un mois plus tôt non', () {
    expect(findSalary([_line(12, 3, 'VIR SALAIRE', 150000)], DateTime(2026, 11))!.cents, 150000);
    expect(findSalary([_line(10, 30, 'VIR SALAIRE', 150000)], DateTime(2026, 11)), isNull);
    expect(findSalary([_line(1, 3, 'VIR SALAIRE', 150000)], DateTime(2026, 11)), isNull);
  });

  test('plusieurs lignes : la plus forte somme est gardée', () {
    final vFlow = findSalary([
      _line(11, 2, 'PRIME PAIE', 30000),
      _line(11, 28, 'VIR SALAIRE', 190000),
    ], DateTime(2026, 11))!;

    expect(vFlow.cents, 190000);
  });

  test('une dépense qui porte le mot salaire n\'est pas un salaire', () {
    expect(findSalary([_line(11, 3, 'PAIE SALAIRE ASSO', -5000)], DateTime(2026, 11)), isNull);
  });

  test('le loyer reçu et l\'impôt payé se retrouvent', () {
    expect(findRent(vLines, DateTime(2026, 12))!.cents, 65000);
    expect(findTaxPayment(vLines, DateTime(2026, 12))!.cents, 21500);
    expect(findTaxPayment(vLines, DateTime(2026, 10)), isNull);
  });

  test('sans ligne, rien n\'est trouvé', () {
    expect(findSalary(const [], DateTime(2026, 11)), isNull);
  });
}
