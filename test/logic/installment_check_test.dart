import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/installment_check.dart';

void main() {
  test('l\'acompte se compare à l\'estimation avec 20 % de tolérance', () {
    expect(checkInstallment(10000, 0), InstallmentCheck.unknown);
    expect(checkInstallment(10000, 10000), InstallmentCheck.ok);
    expect(checkInstallment(8000, 10000), InstallmentCheck.ok);
    expect(checkInstallment(12000, 10000), InstallmentCheck.ok);
    expect(checkInstallment(7900, 10000), InstallmentCheck.tooLow);
    expect(checkInstallment(0, 10000), InstallmentCheck.tooLow);
    expect(checkInstallment(12100, 10000), InstallmentCheck.tooHigh);
  });
}
