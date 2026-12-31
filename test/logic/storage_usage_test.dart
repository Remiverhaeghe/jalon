import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/storage_usage.dart';

Paper _paper(String pId, PaperKind pKind, DateTime pPeriod) =>
    Paper(id: pId, folderId: 'f', kind: pKind, period: pPeriod, proof: '$pId.pdf');

void main() {
  final vNow = DateTime(2026, 12, 31);

  test('le bilan additionne, classe par type et garde les plus gros', () {
    final vReport = storageReport(
      [
        StorageEntry(_paper('a', PaperKind.payslip, DateTime(2026, 1)), 1000),
        StorageEntry(_paper('b', PaperKind.payslip, DateTime(2026, 2)), 3000),
        StorageEntry(_paper('c', PaperKind.bankStatement, DateTime(2026, 3)), 2000),
      ],
      vNow,
      pTop: 2,
    );

    expect(vReport.totalBytes, 6000);
    expect(vReport.byKind, [(PaperKind.payslip, 4000), (PaperKind.bankStatement, 2000)]);
    expect(vReport.biggest.map((pOne) => pOne.paper.id), ['b', 'c']);
  });

  test('les papiers dont la garde est finie comptent avec leur poids', () {
    final vReport = storageReport([
      StorageEntry(_paper('old', PaperKind.phoneBill, DateTime(2020, 1)), 500),
      StorageEntry(_paper('new', PaperKind.phoneBill, DateTime(2026, 11)), 700),
      StorageEntry(_paper('pay', PaperKind.payslip, DateTime(2010, 1)), 900),
    ], vNow);

    expect(vReport.pastRetention, 1);
    expect(vReport.pastRetentionBytes, 500);
  });

  test('le voyant passe à l\'orange à 1 Go et au rouge à 2 Go', () {
    expect(storageLevel(storageWarnBytes - 1), StorageLevel.good);
    expect(storageLevel(storageWarnBytes), StorageLevel.warn);
    expect(storageLevel(storageAlertBytes), StorageLevel.bad);
    expect(storageReport(const [], vNow).level, StorageLevel.good);
  });

  test('les tailles s\'écrivent lisiblement dans les deux langues', () {
    expect(formatBytes(512), '512 o');
    expect(formatBytes(850 * 1024), '850 Ko');
    expect(formatBytes((1.5 * 1024 * 1024).round()), '1,5 Mo');
    expect(formatBytes(2 * 1024 * 1024 * 1024, pLanguage: 'en'), '2.0 GB');
  });
}
