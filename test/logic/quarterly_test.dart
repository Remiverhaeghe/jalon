import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/quarterly.dart';
import 'package:jalon/logic/statement.dart';

StatementLine line(int pMonth, int pDay, String pLabel, int pCents) =>
    StatementLine(date: DateTime(2026, pMonth, pDay), label: pLabel, cents: pCents);

void main() {
  test('le trimestre est fait des trois derniers mois entiers', () {
    expect(lastQuarterMonths(DateTime(2026, 10, 14)), [
      DateTime(2026, 7),
      DateTime(2026, 8),
      DateTime(2026, 9),
    ]);
    expect(lastQuarterMonths(DateTime(2026, 1, 5)), [
      DateTime(2025, 10),
      DateTime(2025, 11),
      DateTime(2025, 12),
    ]);
  });

  test('seules les entrées de revenus des trois mois comptent', () {
    final vSummary = quarterSummary([
      line(8, 1, 'VIR CAF Demo AAH', 90000),
      line(9, 1, 'VIR CAF Demo AAH', 90000),
      line(10, 1, 'VIR CAF Demo AAH', 90000),
      line(10, 3, 'PRLV Loyer Demo', -50000),
      line(11, 1, 'VIR CAF Demo AAH', 90000),
      line(7, 1, 'VIR CAF Demo AAH', 90000),
    ], DateTime(2026, 12, 6));

    expect(vSummary.months, [DateTime(2026, 9), DateTime(2026, 10), DateTime(2026, 11)]);
    expect(vSummary.totalCents, 270000);
    expect(vSummary.complete, isTrue);
  });

  test('un virement vers son propre livret n\'est pas un revenu', () {
    final vSummary = quarterSummary([
      line(9, 1, 'VIR Salaire Demo', 100000),
      line(10, 1, 'RETOUR LIVRET A', 50000),
      line(11, 1, 'VIR Salaire Demo', 100000),
    ], DateTime(2026, 12, 6));

    expect(vSummary.totalCents, 200000);
  });

  test('un mois sans aucune ligne est signalé comme manquant', () {
    final vSummary = quarterSummary([
      line(9, 1, 'VIR Salaire Demo', 100000),
      line(11, 1, 'VIR Salaire Demo', 100000),
    ], DateTime(2026, 12, 6));

    expect(vSummary.missing, [DateTime(2026, 10)]);
    expect(vSummary.complete, isFalse);
  });
}
