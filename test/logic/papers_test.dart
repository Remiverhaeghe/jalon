import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/papers.dart';

PaperRule _rule(
  PaperKind pKind,
  DateTime pFrom, {
  DateTime? pTo,
  PaperCadence? pCadence,
  String pFolder = 'f1',
}) => PaperRule(id: 'r', folderId: pFolder, kind: pKind, from: pFrom, to: pTo, cadence: pCadence);

Paper _paper(PaperKind pKind, DateTime pPeriod, {String pFolder = 'f1'}) =>
    Paper(id: 'p${pPeriod.year}${pPeriod.month}', folderId: pFolder, kind: pKind, period: pPeriod);

void main() {
  final vNow = DateTime(2026, 12, 6);

  group('findMissing', () {
    test('un papier mensuel est attendu jusqu\'au mois dernier, pas celui en cours', () {
      final vMissing = findMissing(
        [_rule(PaperKind.payslip, DateTime(2026, 9, 15))],
        const [],
        vNow,
      );

      expect(vMissing.map((pItem) => pItem.period), [
        DateTime(2026, 9),
        DateTime(2026, 10),
        DateTime(2026, 11),
      ]);
    });

    test('les papiers en main ne sont pas réclamés, seulement les trous', () {
      final vMissing = findMissing(
        [_rule(PaperKind.payslip, DateTime(2026, 9))],
        [
          _paper(PaperKind.payslip, DateTime(2026, 9)),
          _paper(PaperKind.payslip, DateTime(2026, 11)),
        ],
        vNow,
      );

      expect(vMissing.map((pItem) => pItem.period), [DateTime(2026, 10)]);
    });

    test('une fin donnée borne la liste, même ancienne', () {
      final vMissing = findMissing(
        [_rule(PaperKind.payslip, DateTime(2014, 10), pTo: DateTime(2014, 12))],
        [
          _paper(PaperKind.payslip, DateTime(2014, 10)),
          _paper(PaperKind.payslip, DateTime(2014, 12)),
        ],
        vNow,
      );

      expect(vMissing.single.period, DateTime(2014, 11));
    });

    test('un papier annuel est attendu jusqu\'à l\'année dernière', () {
      final vMissing = findMissing(
        [_rule(PaperKind.taxNotice, DateTime(2024, 5))],
        [_paper(PaperKind.taxNotice, DateTime(2024))],
        vNow,
      );

      expect(vMissing.map((pItem) => pItem.period), [DateTime(2025)]);
    });

    test('un papier unique est attendu une fois', () {
      final vRule = _rule(PaperKind.identity, DateTime(2026, 1));

      expect(findMissing([vRule], const [], vNow), hasLength(1));
      expect(findMissing([vRule], [_paper(PaperKind.identity, DateTime(2026))], vNow), isEmpty);
    });

    test('le papier d\'un autre dossier ou d\'un autre type ne compte pas', () {
      final vMissing = findMissing(
        [_rule(PaperKind.payslip, DateTime(2026, 11))],
        [
          _paper(PaperKind.payslip, DateTime(2026, 11), pFolder: 'f2'),
          _paper(PaperKind.rentReceipt, DateTime(2026, 11)),
        ],
        vNow,
      );

      expect(vMissing, hasLength(1));
    });

    test('un rythme choisi remplace celui du type', () {
      final vMissing = findMissing(
        [_rule(PaperKind.insuranceCertificate, DateTime(2026, 8), pCadence: PaperCadence.monthly)],
        const [],
        vNow,
      );

      expect(vMissing, hasLength(4));
    });

    test('les manques de plusieurs règles sont triés du plus ancien au plus récent', () {
      final vMissing = findMissing(
        [
          _rule(PaperKind.rentReceipt, DateTime(2026, 11)),
          _rule(PaperKind.payslip, DateTime(2026, 10)),
        ],
        const [],
        vNow,
      );

      final vPeriods = vMissing.map((pItem) => pItem.period).toList();

      expect(vMissing, hasLength(3));
      expect(vMissing.first.rule.kind, PaperKind.payslip);
      expect(vPeriods, [...vPeriods]..sort());
    });
  });

  group('à-faire', () {
    PaperTodo todo(String pId, {DateTime? pDue, bool pDone = false, String pFolder = 'f1'}) =>
        PaperTodo(
          id: pId,
          folderId: pFolder,
          kind: TodoKind.ask,
          title: pId,
          due: pDue,
          done: pDone,
        );

    test('les faits sont écartés, les datés d\'abord par date, les autres à la fin', () {
      final vOpen = openTodos([
        todo('sans-date'),
        todo('tard', pDue: DateTime(2026, 12, 20)),
        todo('fait', pDue: DateTime(2026, 12, 1), pDone: true),
        todo('tôt', pDue: DateTime(2026, 12, 2)),
        todo('sans-date-bis'),
      ]);

      expect(vOpen.map((pItem) => pItem.id), ['tôt', 'tard', 'sans-date', 'sans-date-bis']);
    });

    test('on peut ne garder que ceux d\'un dossier', () {
      final vOpen = openTodos([todo('a'), todo('b', pFolder: 'f2')], pFolderId: 'f2');

      expect(vOpen.single.id, 'b');
    });
  });

  group('JSON', () {
    test('un dossier, une règle, un papier et un à-faire se relisent à l\'identique', () {
      final vFolder = PaperFolder.fromJson(const PaperFolder(id: 'f1', name: 'Marc test').toJson());
      final vRule = PaperRule.fromJson(
        _rule(
          PaperKind.payslip,
          DateTime(2014, 10),
          pTo: DateTime(2014, 12),
          pCadence: PaperCadence.monthly,
        ).toJson(),
      );
      final vPaper = Paper.fromJson(
        Paper(
          id: 'p',
          folderId: 'f1',
          kind: PaperKind.taxNotice,
          period: DateTime(2025),
          proof: 'p.jpg',
        ).toJson(),
      );
      final vTodo = PaperTodo.fromJson(
        PaperTodo(
          id: 't',
          folderId: 'f1',
          kind: TodoKind.pay,
          title: 'Facture test',
          due: DateTime(2026, 12, 20),
          done: true,
        ).toJson(),
      );

      expect(vFolder!.name, 'Marc test');
      expect(vRule!.to, DateTime(2014, 12));
      expect(vRule.cadence, PaperCadence.monthly);
      expect(vPaper!.proof, 'p.jpg');
      expect(vTodo!.done, isTrue);
      expect(vTodo.due, DateTime(2026, 12, 20));
    });

    test('un contenu abîmé est refusé sans planter', () {
      expect(PaperFolder.fromJson('x'), isNull);
      expect(PaperFolder.fromJson(<String, Object?>{'id': 1}), isNull);
      expect(
        PaperRule.fromJson(<String, Object?>{'id': 'r', 'folder': 'f', 'kind': 'inconnu'}),
        isNull,
      );
      expect(
        Paper.fromJson(<String, Object?>{'id': 'p', 'folder': 'f', 'kind': 'payslip'}),
        isNull,
      );
      expect(PaperTodo.fromJson(<String, Object?>{'id': 't', 'folder': 'f', 'title': 'x'}), isNull);
      expect(PaperKind.fromName('payslip'), PaperKind.payslip);
      expect(PaperKind.fromName(null), isNull);
    });

    test('periodOf ramène au mois, ou à janvier pour un papier annuel', () {
      expect(periodOf(DateTime(2026, 5, 20), PaperCadence.monthly), DateTime(2026, 5));
      expect(periodOf(DateTime(2026, 5, 20), PaperCadence.yearly), DateTime(2026));
    });
  });

  group('avancement d\'une démarche', () {
    const vTodo = PaperTodo(id: 't', folderId: 'f', kind: TodoKind.ask, title: 'Demander');
    final vNow = DateTime(2026, 12, 14, 10);

    test('envoyée, elle garde son jour d\'envoi en passant à en attente', () {
      final vSent = vTodo.withStage(TodoStage.sent, vNow);
      final vWaiting = vSent.withStage(TodoStage.waiting, DateTime(2026, 12, 20));

      expect(vSent.sentOn, DateTime(2026, 12, 14));
      expect(vWaiting.sentOn, DateTime(2026, 12, 14));
      expect(vWaiting.daysSinceSent(DateTime(2026, 12, 20, 8)), 6);
    });

    test('les jours écoulés ignorent l\'heure, y compris sur un envoi en fin de matinée', () {
      final vSent = PaperTodo(
        id: 't',
        folderId: 'f',
        kind: TodoKind.ask,
        title: 'Demande test',
        stage: TodoStage.sent,
        sentOn: DateTime(2026, 11, 16, 10),
      );

      expect(vSent.daysSinceSent(DateTime(2026, 12, 6, 10)), 20);
      expect(vSent.daysSinceSent(DateTime(2026, 12, 6, 0, 5)), 20);
    });

    test('revenir à à faire efface le jour d\'envoi', () {
      final vBack = vTodo.withStage(TodoStage.sent, vNow).withStage(TodoStage.todo, vNow);

      expect(vBack.sentOn, isNull);
      expect(vBack.daysSinceSent(vNow), isNull);
    });

    test('l\'avancement survit au JSON et un ancien fichier reste à faire', () {
      final vBack = PaperTodo.fromJson(vTodo.withStage(TodoStage.waiting, vNow).toJson())!;

      expect(vBack.stage, TodoStage.waiting);
      expect(vBack.sentOn, DateTime(2026, 12, 14));
      expect(PaperTodo.fromJson(vTodo.toJson())!.stage, TodoStage.todo);
    });
  });

  test('une ancienne version se garde dans le JSON, et un papier ordinaire n\'a pas la clé', () {
    final vPaper = Paper(
      id: 'a',
      folderId: 'f',
      kind: PaperKind.payslip,
      period: DateTime(2026, 11),
    );

    expect(vPaper.toJson().containsKey('archived'), isFalse);
    expect(Paper.fromJson(vPaper.toJson())!.archived, isFalse);

    final vOld = vPaper.withArchived(pArchived: true).withBank('cic').withAccount('Joint');

    expect(Paper.fromJson(vOld.toJson())!.archived, isTrue);
  });
}
