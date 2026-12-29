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

  group('stalePapers', () {
    PaperData data(PaperKind pKind, int pYear, {List<PaperRule> pRules = const []}) => PaperData(
      folders: const [PaperFolder(id: 'f', name: 'Dossier test')],
      rules: pRules,
      papers: [Paper(id: 'p', folderId: 'f', kind: pKind, period: DateTime(pYear))],
    );

    test(
      'un avis d\'impôt de deux ans et plus est vieilli, pas avant avril de la deuxième année',
      () {
        expect(
          stalePapers(data(PaperKind.taxNotice, 2024), DateTime(2026, 12, 6)).single.year,
          2024,
        );
        expect(stalePapers(data(PaperKind.taxNotice, 2024), DateTime(2026, 2, 6)), isEmpty);
        expect(stalePapers(data(PaperKind.taxNotice, 2025), DateTime(2026, 12, 6)), isEmpty);
        expect(stalePapers(data(PaperKind.taxNotice, 2023), DateTime(2026, 2, 6)), hasLength(1));
      },
    );

    test('une attestation d\'assurance de l\'an dernier se rappelle dès avril', () {
      expect(
        stalePapers(data(PaperKind.insuranceCertificate, 2025), DateTime(2026, 5)),
        hasLength(1),
      );
      expect(stalePapers(data(PaperKind.insuranceCertificate, 2025), DateTime(2026, 3)), isEmpty);
      expect(stalePapers(data(PaperKind.insuranceCertificate, 2026), DateTime(2026, 12)), isEmpty);
    });

    test('un relevé de retraite de l\'an dernier est vieilli dès avril', () {
      expect(
        stalePapers(data(PaperKind.pensionStatement, 2025), DateTime(2026, 5)).single.kind,
        PaperKind.pensionStatement,
      );
      expect(stalePapers(data(PaperKind.pensionStatement, 2025), DateTime(2026, 3)), isEmpty);
      expect(stalePapers(data(PaperKind.energyCheque, 2020), DateTime(2026, 12)), isEmpty);
    });

    test('un papier déjà réclamé par une règle ou d\'une autre sorte n\'est pas répété', () {
      final vRule = PaperRule(
        id: 'r',
        folderId: 'f',
        kind: PaperKind.lifeInsurance,
        from: DateTime(2020),
      );

      expect(
        stalePapers(data(PaperKind.lifeInsurance, 2020, pRules: [vRule]), DateTime(2026, 12)),
        isEmpty,
      );
      expect(stalePapers(data(PaperKind.payslip, 2020), DateTime(2026, 12)), isEmpty);
      expect(stalePapers(const PaperData(), DateTime(2026, 12)), isEmpty);
    });
  });
}
