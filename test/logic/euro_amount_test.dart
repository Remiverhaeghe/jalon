import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/euro_amount.dart';

void main() {
  test('les écritures françaises d\'un montant se lisent en centimes', () {
    expect(parseEuroCents('1 234,56'), 123456);
    expect(parseEuroCents('1.234,56'), 123456);
    expect(parseEuroCents('1\u00a0234,5'), 123450);
    expect(parseEuroCents('1234'), 123400);
    expect(parseEuroCents('12.50'), 1250);
    expect(parseEuroCents('1.234'), 123400);
  });

  test('ce qui n\'est pas un montant n\'en est pas un', () {
    expect(parseEuroCents(''), isNull);
    expect(parseEuroCents('abc'), isNull);
    expect(parseEuroCents('12,345'), isNull);
    expect(parseEuroCents('1,2,3'), isNull);
    expect(parseEuroCents(',50'), isNull);
  });
}
