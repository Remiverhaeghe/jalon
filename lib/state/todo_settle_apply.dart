import '../logic/statement.dart';
import '../logic/todo_settle.dart';
import 'papers_controller.dart';

/// Coche les à-faire « payer » dont le prélèvement est dans les relevés ; renvoie leur nombre.
Future<int> settlePaidTodos(PapersController pPapers, List<StatementLine> pLines) async {
  final vIds = paidTodoIds(pPapers.data.todos, pLines);
  for (final vId in vIds) {
    await pPapers.setTodoDone(vId, pDone: true);
  }

  return vIds.length;
}
