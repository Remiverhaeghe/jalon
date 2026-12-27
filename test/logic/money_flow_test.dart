import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/money_flow.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/logic/statement_categories.dart';

StatementLine _line(int pMonth, String pLabel, int pCents) =>
    StatementLine(date: DateTime(2026, pMonth, 5), label: pLabel, cents: pCents);

void main() {
  final vLines = [
    _line(10, 'Salaire fictif', 300000),
    _line(10, 'Carrefour', -60000),
    _line(10, 'Netflix', -1500),
    _line(11, 'Salaire fictif', 300000),
    _line(11, 'Carrefour', -40000),
    _line(11, 'Carrefour Market', -20000),
    _line(11, 'VIR LIVRET A', -50000),
  ];

  test('le dernier mois : familles, épargné et reste, de la plus grosse à la plus petite', () {
    final vFlow = moneyFlow(vLines, 1)!;

    expect(vFlow.incomeCents, 300000);
    expect(vFlow.totalCents, 300000);
    expect(vFlow.slices.first.category, StatementCategory.groceries);
    expect(vFlow.slices.first.cents, 60000);
    expect(vFlow.slices.where((pSlice) => pSlice.kind == FlowKind.saved).single.cents, 50000);
    expect(vFlow.slices.last.kind, FlowKind.left);
    expect(vFlow.slices.last.cents, 190000);
    expect(vFlow.percentOf(vFlow.slices.first), 20);
  });

  test('trois mois couvrent aussi le mois d\'avant', () {
    final vFlow = moneyFlow(vLines, 3)!;

    expect(vFlow.incomeCents, 600000);
    expect(vFlow.slices.first.cents, 120000);
  });

  test('sans ligne, pas de flux', () {
    expect(moneyFlow(const [], 1), isNull);
  });

  test('dépenses au-dessus des revenus : pas de reste', () {
    final vFlow = moneyFlow([
      _line(11, 'Salaire fictif', 10000),
      _line(11, 'Carrefour', -30000),
    ], 1)!;

    expect(vFlow.totalCents, 30000);
    expect(vFlow.slices.any((pSlice) => pSlice.kind == FlowKind.left), isFalse);
  });

  test('les plus gros commerçants d\'une famille, regroupés', () {
    final vTop = topMerchants(vLines, StatementCategory.groceries, 3);

    expect(vTop.first.cents, 100000);
    expect(vTop.first.count, 2);
    expect(vTop.last.cents, 20000);
  });
}
