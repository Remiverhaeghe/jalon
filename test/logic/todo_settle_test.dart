import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/logic/todo_settle.dart';

PaperTodo _todo({
  String pId = 't',
  String pTitle = 'Taxe foncière 2026 : 1234,56 €',
  DateTime? pDue,
  TodoKind pKind = TodoKind.pay,
  bool pDone = false,
}) => PaperTodo(
  id: pId,
  folderId: 'f',
  kind: pKind,
  title: pTitle,
  due: pDue ?? DateTime(2026, 10, 15),
  done: pDone,
);

StatementLine _line(DateTime pDate, int pCents) =>
    StatementLine(date: pDate, label: 'PRELEVEMENT TEST', cents: pCents);

void main() {
  test('un prélèvement de la même somme près de la date limite règle l\'à-faire', () {
    final vLines = [_line(DateTime(2026, 10, 14), -123456)];

    expect(paidTodoIds([_todo()], vLines), ['t']);
  });

  test('une autre somme, un crédit ou une date trop loin ne règlent rien', () {
    expect(paidTodoIds([_todo()], [_line(DateTime(2026, 10, 14), -123400)]), isEmpty);
    expect(paidTodoIds([_todo()], [_line(DateTime(2026, 10, 14), 123456)]), isEmpty);
    expect(paidTodoIds([_todo()], [_line(DateTime(2026, 6, 1), -123456)]), isEmpty);
    expect(paidTodoIds([_todo()], [_line(DateTime(2026, 12, 1), -123456)]), isEmpty);
  });

  test('un à-faire déjà fait, d\'une autre sorte, sans date ni somme est laissé', () {
    final vLines = [_line(DateTime(2026, 10, 14), -123456)];

    expect(paidTodoIds([_todo(pDone: true)], vLines), isEmpty);
    expect(paidTodoIds([_todo(pKind: TodoKind.ask)], vLines), isEmpty);
    expect(paidTodoIds([_todo(pTitle: 'Payer la taxe')], vLines), isEmpty);
    expect(
      paidTodoIds([
        const PaperTodo(id: 'x', folderId: 'f', kind: TodoKind.pay, title: 'A 1234,56 €'),
      ], vLines),
      isEmpty,
    );
  });

  test('un remboursement attendu se règle par un versement de la même somme', () {
    final vTodo = _todo(
      pTitle: 'Impôt 2025 : remboursement de 1 234,56 €',
      pKind: TodoKind.other,
      pDue: DateTime(2026, 8, 20),
    );

    expect(paidTodoIds([vTodo], [_line(DateTime(2026, 8, 21), 123456)]), ['t']);
    expect(paidTodoIds([vTodo], [_line(DateTime(2026, 8, 21), -123456)]), isEmpty);
  });
}
