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
}
