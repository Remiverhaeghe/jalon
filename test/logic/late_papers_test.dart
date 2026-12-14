import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/late_papers.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/storage/paper_store.dart';

void main() {
  final vNow = DateTime(2026, 12, 6);
  final vData = PaperData(
    folders: const [PaperFolder(id: 'f', name: 'Dossier test')],
    rules: [PaperRule(id: 'r', folderId: 'f', kind: PaperKind.payslip, from: DateTime(2026, 8))],
    papers: [Paper(id: 'p', folderId: 'f', kind: PaperKind.payslip, period: DateTime(2026, 9))],
  );

  test('les papiers absents depuis deux mois ou plus sont listés, le plus ancien d\'abord', () {
    final vLate = latePapers(vData, vNow);

    expect(vLate.map((pOne) => pOne.missing.period), [DateTime(2026, 8), DateTime(2026, 10)]);
    expect(vLate.map((pOne) => pOne.months), [4, 2]);
    expect(vLate.first.folder.name, 'Dossier test');
  });

  test('le seuil se règle et une règle sans dossier est ignorée', () {
    expect(latePapers(vData, vNow, pMinMonths: 3).map((pOne) => pOne.months), [4]);
    final vOrphan = PaperData(
      rules: [PaperRule(id: 'r', folderId: 'x', kind: PaperKind.payslip, from: DateTime(2026, 1))],
    );

    expect(latePapers(vOrphan, vNow), isEmpty);
  });
}
