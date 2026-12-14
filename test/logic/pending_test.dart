import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/pending.dart';
import 'package:jalon/storage/paper_store.dart';

void main() {
  final vNow = DateTime(2026, 12, 14, 10);
  const vFolder = PaperFolder(id: 'f', name: 'Dossier test');

  PaperTodo todo(
    String pId,
    TodoStage pStage,
    DateTime? pSent, {
    bool pDone = false,
    String pFolder = 'f',
  }) => PaperTodo(
    id: pId,
    folderId: pFolder,
    kind: TodoKind.ask,
    title: 'Demande $pId',
    stage: pStage,
    sentOn: pSent,
    done: pDone,
  );

  test('seules les démarches ouvertes et parties sont listées, les plus anciennes d\'abord', () {
    final vPending = pendingTodos(
      PaperData(
        folders: const [vFolder],
        todos: [
          todo('a', TodoStage.sent, DateTime(2026, 12, 10)),
          todo('b', TodoStage.waiting, DateTime(2026, 11, 20)),
          todo('c', TodoStage.accepted, DateTime(2026, 11, 1)),
          todo('d', TodoStage.todo, null),
          todo('e', TodoStage.incomplete, DateTime(2026, 12, 1), pDone: true),
          todo('f', TodoStage.sent, DateTime(2026, 12, 2), pFolder: 'absent'),
        ],
      ),
      vNow,
    );

    expect([for (final vOne in vPending) vOne.todo.id], ['b', 'a']);
    expect(vPending.first.days, 24);
    expect(vPending.first.isDue(followUpAfterDays), isTrue);
    expect(vPending.last.isDue(followUpAfterDays), isFalse);
  });

  test('le journal garde l\'ordre, survit au JSON et ignore une ligne vide', () {
    final vTodo = todo('a', TodoStage.sent, DateTime(2026, 12, 10)).withNotes([
      TodoNote(on: DateTime(2026, 12, 11), text: 'Appel, rappelé demain'),
      TodoNote(on: DateTime(2026, 12, 12), text: 'Dossier incomplet'),
    ]);

    final vBack = PaperTodo.fromJson(vTodo.toJson())!;

    expect(
      [for (final vNote in vBack.notes) vNote.text],
      ['Appel, rappelé demain', 'Dossier incomplet'],
    );
    expect(vBack.notes.first.on, DateTime(2026, 12, 11));
    expect(TodoNote.fromJson({'on': '2026-12-11', 'text': ''}), isNull);
    expect(vBack.withStage(TodoStage.refused, vNow).notes.length, 2);
  });
}
