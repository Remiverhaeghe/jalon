import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/identity_documents.dart';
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
        todo(done: true, stage: TodoStage.waiting, sent: DateTime(2026, 1, 6), notes: [vJan, vFeb]),
      );

      expect(vMerged.done, isTrue);
      expect(vMerged.stage, TodoStage.waiting);
      expect(vMerged.sentOn, DateTime(2026, 1, 6));
      expect(vMerged.notes.map((v) => v.text), ['appel', 'mail']);
    });

    test('à égalité, le local reste et rien n\'est compté', () {
      const vSame = PaperData();
      final vLocal = PaperData(
        todos: [todo(stage: TodoStage.sent, sent: DateTime(2026, 1, 6))],
      );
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
  group('papiers et règles présents des deux côtés', () {
    Paper paper({String? proof}) => Paper(
      id: 'p',
      folderId: 'f',
      kind: PaperKind.payslip,
      period: DateTime(2026, 1),
      proof: proof,
    );
    PaperRule rule({DateTime? to, PaperCadence? cadence}) => PaperRule(
      id: 'r',
      folderId: 'f',
      kind: PaperKind.payslip,
      from: DateTime(2026, 1),
      to: to,
      cadence: cadence,
    );

    test('la photo prise d\'un seul côté est gardée, celle du local passe avant', () {
      final vMerge = mergePapers(
        PaperData(papers: [paper()]),
        PaperData(papers: [paper(proof: 'distant.jpg')]),
      );

      expect(vMerge.data.papers.single.proof, 'distant.jpg');
      expect(vMerge.updated, 1);
      expect(vMerge.added, 0);
      expect(
        mergePapers(
          PaperData(papers: [paper(proof: 'local.jpg')]),
          PaperData(papers: [paper(proof: 'distant.jpg')]),
        ).data.papers.single.proof,
        'local.jpg',
      );
      expect(mergePapers(PaperData(papers: [paper()]), PaperData(papers: [paper()])).updated, 0);
    });

    test('une règle arrêtée d\'un seul côté reste arrêtée', () {
      final vMerge = mergePapers(
        PaperData(rules: [rule()]),
        PaperData(
          rules: [rule(to: DateTime(2026, 6), cadence: PaperCadence.yearly)],
        ),
      );

      expect(vMerge.data.rules.single.to, DateTime(2026, 6));
      expect(vMerge.data.rules.single.cadence, PaperCadence.yearly);
      expect(vMerge.updated, 1);
      expect(
        mergePapers(
          PaperData(rules: [rule(to: DateTime(2026, 3))]),
          PaperData(rules: [rule(to: DateTime(2026, 6))]),
        ).data.rules.single.to,
        DateTime(2026, 3),
      );
      expect(mergePapers(PaperData(rules: [rule()]), PaperData(rules: [rule()])).updated, 0);
    });

    test('un papier ou une règle nouveaux de l\'autre côté s\'ajoutent une seule fois', () {
      final vMerge = mergePapers(
        const PaperData(),
        PaperData(papers: [paper(), paper()], rules: [rule(), rule()]),
      );

      expect(vMerge.data.papers, hasLength(1));
      expect(vMerge.data.rules, hasLength(1));
      expect(vMerge.added, 2);
    });
  });
  group('dossiers et pièces d\'identité modifiés des deux côtés', () {
    PaperFolder folder(String pName, {DateTime? at}) =>
        PaperFolder(id: '1', name: pName, updatedAt: at);
    IdentityDocument identity(String pLabel, {DateTime? at}) => IdentityDocument(
      id: 'i',
      folderId: '1',
      kind: IdentityKind.values.first,
      label: pLabel,
      updatedAt: at,
    );

    test('le dossier modifié en dernier l\'emporte, la version locale à égalité ou sans date', () {
      final vOld = DateTime(2026, 1, 1);
      final vNew = DateTime(2026, 2, 1);
      String name(PaperFolder pLocal, PaperFolder pRemote) =>
          mergePapers(
            PaperData(folders: [pLocal]),
            PaperData(folders: [pRemote]),
          ).data.folders.single.name;

      expect(name(folder('Local', at: vOld), folder('Distant', at: vNew)), 'Distant');
      expect(name(folder('Local', at: vNew), folder('Distant', at: vOld)), 'Local');
      expect(name(folder('Local', at: vNew), folder('Distant', at: vNew)), 'Local');
      expect(name(folder('Local'), folder('Distant', at: vNew)), 'Distant');
      expect(name(folder('Local', at: vOld), folder('Distant')), 'Local');
      expect(name(folder('Local'), folder('Distant')), 'Local');
      expect(
        mergePapers(
          PaperData(folders: [folder('Local', at: vOld)]),
          PaperData(folders: [folder('Distant', at: vNew)]),
        ).updated,
        1,
      );
    });

    test('la pièce d\'identité modifiée en dernier l\'emporte', () {
      final vMerge = mergePapers(
        PaperData(identities: [identity('local', at: DateTime(2026, 1, 1))]),
        PaperData(identities: [identity('distant', at: DateTime(2026, 3, 1))]),
      );

      expect(vMerge.data.identities.single.label, 'distant');
      expect(vMerge.updated, 1);
      expect(
        mergePapers(
          PaperData(identities: [identity('local')]),
          PaperData(identities: [identity('distant')]),
        ).data.identities.single.label,
        'local',
      );
    });

    test('la date de modification survit à l\'écriture et à la relecture', () {
      final vAt = DateTime(2026, 5, 6, 7, 8, 9);

      expect(PaperFolder.fromJson(folder('A', at: vAt).toJson())!.updatedAt, vAt);
      expect(IdentityDocument.fromJson(identity('A', at: vAt).toJson())!.updatedAt, vAt);
      expect(PaperFolder.fromJson(folder('A').toJson())!.updatedAt, isNull);
      expect(PaperFolder.fromJson({'id': '1', 'name': 'A', 'at': 'abc'})!.updatedAt, isNull);
      expect(folder('A', at: vAt).withOwner('x').updatedAt, vAt);
      expect(folder('A').withOwner('x', pAt: vAt).updatedAt, vAt);
    });
  });
}
