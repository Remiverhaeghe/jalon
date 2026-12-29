import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/convention_minimum.dart';
import 'package:jalon/logic/demo_household.dart';
import 'package:jalon/logic/papers.dart';

void main() {
  final vNow = DateTime(2026, 12, 29);
  final vHome = demoHousehold(vNow);

  test('le foyer est entièrement fictif : tout est repérable par son préfixe ou son nom', () {
    expect(vHome.folders.single.name, demoPersonName);
    expect(vHome.papers.every((pPaper) => pPaper.id.startsWith('demo-')), isTrue);
    expect(vHome.items.every((pItem) => pItem.id.startsWith('demo-')), isTrue);
    expect(vHome.loan.id, startsWith('demo-'));
    expect(vHome.papers.every((pPaper) => pPaper.proof == null), isTrue);
  });

  test('six bulletins consécutifs, du plus ancien au plus récent, chiffrés', () {
    expect(vHome.payslips, hasLength(6));
    expect(vHome.payslips.first.period, DateTime(2026, 6));
    expect(vHome.payslips.last.period, DateTime(2026, 11));
    expect(vHome.payslips.every((pSlip) => pSlip.grossCents != null), isTrue);
  });

  test('les papiers ont des trous pour que les rappels servent', () {
    final vRent = vHome.papers.where((pPaper) => pPaper.kind == PaperKind.rentReceipt);

    expect(vRent, hasLength(3));
    expect(vRent.map((pPaper) => pPaper.period.month), isNot(contains(DateTime(2026, 9).month)));
  });

  test('le poste fictif est un cadre Syntec avec de l\'ancienneté', () {
    expect(vHome.job.convention, contains('Syntec'));
    expect(vHome.job.coefficient, '170');
    expect(vHome.job.seniorityMonths(vNow), greaterThan(24));
  });

  test('son brut est au-dessus du minimum de sa grille', () {
    final vMinimum = syntecMinimum(vHome.job, vHome.payslips.last.grossCents, vNow);

    expect(vMinimum?.verdict, MinimumVerdict.above);
  });
}
