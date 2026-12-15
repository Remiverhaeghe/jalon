import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/follow_up_reminders.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/pending.dart';
import 'package:jalon/storage/paper_store.dart';

PaperTodo sent(String pId, DateTime pOn) => PaperTodo(
  id: pId,
  folderId: 'f',
  kind: TodoKind.ask,
  title: 'Demande $pId',
  stage: TodoStage.sent,
  sentOn: pOn,
);

void main() {
  final vNow = DateTime(2026, 12, 6, 10);

  List<PendingTodo> pending(List<PaperTodo> pTodos) => pendingTodos(
    PaperData(
      folders: const [PaperFolder(id: 'f', name: 'Dossier test')],
      todos: pTodos,
    ),
    vNow,
  );

  test('le rappel tombe le jour où la démarche atteint le délai, à 9 h', () {
    final vList = followUpReminders(
      pending([sent('a', DateTime(2026, 12, 1))]),
      vNow,
      pAfterDays: 15,
    );

    expect(vList.single.at, DateTime(2026, 12, 16, 9));
    expect(vList.single.title, 'Demande a');
    expect(vList.single.days, 15);
  });

  test('un délai déjà dépassé n\'est pas reprogrammé', () {
    final vList = followUpReminders(
      pending([sent('vieux', DateTime(2026, 11, 1))]),
      vNow,
      pAfterDays: 15,
    );

    expect(vList, isEmpty);
  });

  test('les rappels sont triés et limités', () {
    final vList = followUpReminders(
      pending([
        sent('tard', DateTime(2026, 12, 5)),
        sent('tot', DateTime(2026, 12, 2)),
        sent('milieu', DateTime(2026, 12, 3)),
      ]),
      vNow,
      pAfterDays: 15,
      pMax: 2,
    );

    expect([for (final vOne in vList) vOne.title], ['Demande tot', 'Demande milieu']);
  });

  test('deux rappels identiques sont égaux', () {
    final vA = FollowUpReminder(at: DateTime(2026, 12, 16, 9), title: 'X', days: 15);
    final vB = FollowUpReminder(at: DateTime(2026, 12, 16, 9), title: 'X', days: 15);

    expect(vA, vB);
    expect(vA.hashCode, vB.hashCode);
  });
}
