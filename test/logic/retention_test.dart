import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/retention.dart';

Paper paper(PaperKind pKind, DateTime pPeriod) => Paper(
  id: '${pKind.name}${pPeriod.year}${pPeriod.month}',
  folderId: 'f',
  kind: pKind,
  period: pPeriod,
);

void main() {
  test('les bulletins, pièces d\'identité et autres se gardent sans limite', () {
    expect(keepUntil(paper(PaperKind.payslip, DateTime(2001, 1))), isNull);
    expect(
      isPastRetention(paper(PaperKind.identity, DateTime(1990)), DateTime(2026, 12, 19)),
      isFalse,
    );
    expect(retentionYears(PaperKind.other), isNull);
  });

  test('le délai court depuis la fin du mois pour un papier mensuel', () {
    expect(keepUntil(paper(PaperKind.rentReceipt, DateTime(2023, 2))), DateTime(2026, 2, 28));
    expect(keepUntil(paper(PaperKind.phoneBill, DateTime(2024, 12))), DateTime(2025, 12, 31));
    expect(keepUntil(paper(PaperKind.bankStatement, DateTime(2024, 2))), DateTime(2029, 2, 28));
  });

  test('le délai court depuis la fin de l\'année pour un papier annuel', () {
    expect(keepUntil(paper(PaperKind.taxNotice, DateTime(2023))), DateTime(2026, 12, 31));
    expect(
      keepUntil(paper(PaperKind.insuranceCertificate, DateTime(2024))),
      DateTime(2026, 12, 31),
    );
  });

  test('le dernier jour on garde encore, le lendemain on peut jeter', () {
    final vReceipt = paper(PaperKind.rentReceipt, DateTime(2023, 2));

    expect(isPastRetention(vReceipt, DateTime(2026, 2, 28, 18)), isFalse);
    expect(isPastRetention(vReceipt, DateTime(2026, 3, 1)), isTrue);
  });

  test('la liste des papiers à jeter est triée du plus ancien au plus récent', () {
    final vPapers = [
      paper(PaperKind.phoneBill, DateTime(2024, 6)),
      paper(PaperKind.phoneBill, DateTime(2023, 1)),
      paper(PaperKind.phoneBill, DateTime(2026, 11)),
      paper(PaperKind.payslip, DateTime(2000, 1)),
    ];

    final vOld = pastRetention(vPapers, DateTime(2026, 12, 19));

    expect(vOld.map((v) => v.period), [DateTime(2023, 1), DateTime(2024, 6)]);
  });
}
