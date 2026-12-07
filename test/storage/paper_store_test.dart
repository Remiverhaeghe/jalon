import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/storage/paper_store.dart';

void main() {
  late Directory folder;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('jalon-papiers');
    addTearDown(() => folder.deleteSync(recursive: true));
  });

  PaperData sample() => PaperData(
    folders: const [PaperFolder(id: 'f', name: 'Dossier test')],
    rules: [
      PaperRule(id: 'r', folderId: 'f', kind: PaperKind.payslip, from: DateTime(2026, 9)),
    ],
    papers: [
      Paper(id: 'p', folderId: 'f', kind: PaperKind.payslip, period: DateTime(2026, 9)),
    ],
    todos: const [
      PaperTodo(id: 't', folderId: 'f', kind: TodoKind.pay, title: 'Facture test'),
    ],
  );

  test('un fichier absent donne des papiers vides', () async {
    final vStore = FilePaperStore(File('${folder.path}/papiers.json'));

    expect((await vStore.load()).folders, isEmpty);
  });

  test('ce qu\'on range se relit à l\'identique', () async {
    final vStore = FilePaperStore(File('${folder.path}/papiers.json'));
    await vStore.save(sample());

    final vBack = await vStore.load();

    expect(vBack.folders.single.name, 'Dossier test');
    expect(vBack.rules.single.kind, PaperKind.payslip);
    expect(vBack.papers.single.period, DateTime(2026, 9));
    expect(vBack.todos.single.title, 'Facture test');
  });

  test('un fichier abîmé est mis de côté plutôt qu\'écrasé', () async {
    final vFile = File('${folder.path}/papiers.json')..writeAsStringSync('{pas du json');
    final vStore = FilePaperStore(vFile);

    expect((await vStore.load()).folders, isEmpty);
    expect(File('${vFile.path}.abime').existsSync(), isTrue);
  });

  test('les éléments abîmés sont écartés, les autres gardés', () {
    final vData = PaperData.fromJson({
      'folders': [
        {'id': 'f', 'name': 'Dossier test'},
        'n\'importe quoi',
      ],
      'rules': 'pas une liste',
      'papers': [<String, Object?>{}],
    });

    expect(vData.folders, hasLength(1));
    expect(vData.rules, isEmpty);
    expect(vData.papers, isEmpty);
    expect(PaperData.fromJson(42).folders, isEmpty);
  });

  test('la version mémoire garde ce qu\'on y range', () async {
    final vStore = MemoryPaperStore();
    await vStore.save(sample());

    expect((await vStore.load()).folders, hasLength(1));
  });
}
