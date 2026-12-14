import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/payslip_codec.dart';
import 'package:jalon/logic/payslips.dart';

void main() {
  test('un bulletin fait un aller-retour en JSON', () {
    final vSlip = PayslipFacts(
      period: DateTime(2026, 3),
      baseCents: 210000,
      rateTenThousandths: 138500,
      bonusCents: 5000,
      leavePrevBalance: 300,
      leaveCurAcquired: 417,
      leaveCurTaken: 0,
      leaveCurBalance: 417,
    );

    final vBack = payslipFromJson(payslipToJson(vSlip))!;

    expect(vBack.period, DateTime(2026, 3));
    expect(vBack.baseCents, 210000);
    expect(vBack.rateTenThousandths, 138500);
    expect(vBack.bonusCents, 5000);
    expect(vBack.leavePrevBalance, 300);
    expect(vBack.leaveCurAcquired, 417);
    expect(vBack.leaveCurTaken, 0);
    expect(vBack.leavePrevAcquired, isNull);
  });

  test('un bulletin sans mois lisible est ignoré', () {
    expect(payslipFromJson({'base': 1}), isNull);
    expect(payslipFromJson('texte'), isNull);
  });

  test('la liste est triée, un mois n\'est gardé qu\'une fois et le reste est ignoré', () {
    final vSlips = payslipsFromJson([
      {'period': '2026-05-01', 'base': 1},
      {'period': '2026-03-15', 'base': 2},
      {'period': '2026-05-20', 'base': 3},
      'abîmé',
    ]);

    expect(vSlips.map((pSlip) => pSlip.period), [DateTime(2026, 3), DateTime(2026, 5)]);
    expect(vSlips.last.baseCents, 3);
    expect(payslipsFromJson(null), isEmpty);
  });

  test('les nombres saisis acceptent la virgule et refusent le reste', () {
    expect(parseCenti('14,58'), 1458);
    expect(parseCenti(' 1 234.5 '), 123450);
    expect(parseCenti('0'), 0);
    expect(parseCenti('-3'), isNull);
    expect(parseCenti('abc'), isNull);
    expect(parseCenti('inf'), isNull);
    expect(parseTenThousandths('13,85'), 138500);
    expect(parseTenThousandths(''), isNull);
  });

  test('les jours et les pourcentages s\'écrivent à la française ou à l\'anglaise', () {
    expect(formatDays(1458), '14,58');
    expect(formatDays(1458, pLanguage: 'en'), '14.58');
    expect(formatDays(0), '0,00');
    expect(formatPercent(518), '5,18');
    expect(formatPercent(-250, pLanguage: 'en'), '-2.50');
  });
}
