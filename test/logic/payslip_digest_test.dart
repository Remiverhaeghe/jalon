import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/payslip_digest.dart';
import 'package:jalon/logic/payslips.dart';

void main() {
  test('un seul bulletin : pas de résumé', () {
    expect(payslipDigest([PayslipFacts(period: DateTime(2026, 11), netCents: 100000)]), isNull);
  });

  test('net, brut et congés comparés aux deux derniers bulletins', () {
    final vDigest = payslipDigest([
      PayslipFacts(
        period: DateTime(2026, 11),
        netCents: 150000,
        grossCents: 190000,
        leaveCurBalance: 1500,
      ),
      PayslipFacts(
        period: DateTime(2026, 10),
        netCents: 148000,
        grossCents: 190000,
        leaveCurBalance: 1250,
      ),
      PayslipFacts(period: DateTime(2026, 9), netCents: 1),
    ])!;

    expect(vDigest.netDiffCents, 2000);
    expect(vDigest.grossDiffCents, 0);
    expect(vDigest.leaveDiffCenti, 250);
  });

  test('une valeur absente sur l\'un des deux : pas de différence', () {
    final vDigest = payslipDigest([
      PayslipFacts(period: DateTime(2026, 10), netCents: 100000),
      PayslipFacts(period: DateTime(2026, 11), netCents: 90000),
    ])!;

    expect(vDigest.netDiffCents, -10000);
    expect(vDigest.leaveDiffCenti, isNull);
    expect(
      payslipDigest([
        PayslipFacts(period: DateTime(2026, 10)),
        PayslipFacts(period: DateTime(2026, 11)),
      ]),
      isNull,
    );
  });
}
