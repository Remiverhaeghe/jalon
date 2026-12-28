import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/state/todo_settle_apply.dart';
import 'package:jalon/storage/paper_store.dart';

void main() {
  test('le prélèvement trouvé coche l\'à-faire, une seule fois', () async {
    final vPapers = PapersController(MemoryPaperStore(), clock: () => DateTime(2026, 12, 6));
    await vPapers.load();
    final vFolder = await vPapers.addFolder('Marc Fictif');
    await vPapers.addTodo(
      vFolder.id,
      TodoKind.pay,
      'Taxe foncière 2026 : 1234,56 €',
      pDue: DateTime(2026, 10, 15),
    );
    final vLines = [
      StatementLine(date: DateTime(2026, 10, 14), label: 'PRELEVEMENT TEST', cents: -123456),
    ];

    expect(await settlePaidTodos(vPapers, vLines), 1);
    expect(vPapers.data.todos.single.done, isTrue);
    expect(await settlePaidTodos(vPapers, vLines), 0);
  });
}
