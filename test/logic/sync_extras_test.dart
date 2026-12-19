import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/sync_extras.dart';
import 'package:jalon/storage/paper_store.dart';

void main() {
  test('les papiers de l\'autre côté s\'ajoutent, ce qui existe déjà reste local', () {
    const vLocal = PaperData(
      folders: [PaperFolder(id: '1', name: 'Local')],
    );
    const vRemote = PaperData(
      folders: [
        PaperFolder(id: '1', name: 'Distant'),
        PaperFolder(id: '2', name: 'Nouveau'),
      ],
    );

    final vMerge = mergePapers(vLocal, vRemote);

    expect(vMerge.data.folders.map((v) => v.name), ['Local', 'Nouveau']);
    expect(vMerge.added, 1);
    expect(mergePapers(vLocal, vLocal).added, 0);
    expect(mergePapers(const PaperData(), const PaperData()).data.folders, isEmpty);
  });

  test('les réglages ajoutent les clés qui manquent, sans rien écraser ni toucher aux exclues', () {
    final vMerge = mergeSettings(
      {'cars': 'local', 'meters': null},
      {'cars': 'distant', 'meters': 'x', 'claims': 'y', 'deletedItems': 'z', 'vide': null},
      pSkip: const {'deletedItems'},
    );

    expect(vMerge.data, {'cars': 'local', 'meters': 'x', 'claims': 'y'});
    expect(vMerge.added, 2);
  });

  group('démarches présentes des deux côtés', () {
    PaperTodo todo({
      bool done = false,
      TodoStage stage = TodoStage.todo,
      List<TodoNote> notes = const [],
      DateTime? sent,
    }) => PaperTodo(
      id: 't',
      folderId: 'f',
      kind: TodoKind.ask,
      title: 'Titre',
      done: done,
      stage: stage,
      sentOn: sent,
      notes: notes,
    );

    final vJan = TodoNote(on: DateTime(2026, 1, 5), text: 'appel');
    final vFeb = TodoNote(on: DateTime(2026, 2, 5), text: 'mail');

    test('le plus avancé et le fait gagnent, les notes des deux journaux se rejoignent', () {
      final vMerged = mergeTodo(
        todo(notes: [vFeb]),
        todo(
          done: true,
          stage: TodoStage.waiting,
          sent: DateTime(2026, 1, 6),
          notes: [vJan, vFeb],
        ),
      );

      expect(vMerged.done, isTrue);
      expect(vMerged.stage, TodoStage.waiting);
      expect(vMerged.sentOn, DateTime(2026, 1, 6));
      expect(vMerged.notes.map((v) => v.text), ['appel', 'mail']);
    });

    test('à égalité, le local reste et rien n\'est compté', () {
      const vSame = PaperData();
      final vLocal = PaperData(todos: [todo(stage: TodoStage.sent, sent: DateTime(2026, 1, 6))]);
      final vBehind = PaperData(todos: [todo()]);

      expect(mergePapers(vLocal, vBehind).data.todos.single.stage, TodoStage.sent);
      expect(mergePapers(vLocal, vBehind).updated, 0);
      expect(mergePapers(vLocal, vLocal).updated, 0);
      expect(mergePapers(vSame, vBehind).added, 1);
    });

    test('une démarche avancée ailleurs est comptée comme mise à jour', () {
      final vLocal = PaperData(todos: [todo()]);
      final vRemote = PaperData(todos: [todo(stage: TodoStage.accepted, done: true)]);

      final vMerge = mergePapers(vLocal, vRemote);

      expect(vMerge.updated, 1);
      expect(vMerge.added, 0);
      expect(vMerge.data.todos.single.stage, TodoStage.accepted);
    });
  });
}
