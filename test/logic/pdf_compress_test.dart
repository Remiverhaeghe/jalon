import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/pdf_compress.dart';

void main() {
  const vMega = 1024 * 1024;

  test('un scan lourd sans texte vaut d\'être allégé', () {
    expect(worthCompressing(pBytes: 6 * vMega, pPages: 2, pHasText: false), isTrue);
  });

  test('un PDF avec texte, léger, vide ou trop long est laissé tel quel', () {
    expect(worthCompressing(pBytes: 6 * vMega, pPages: 2, pHasText: true), isFalse);
    expect(worthCompressing(pBytes: 600 * 1024, pPages: 2, pHasText: false), isFalse);
    expect(worthCompressing(pBytes: 6 * vMega, pPages: 0, pHasText: false), isFalse);
    expect(
      worthCompressing(pBytes: 90 * vMega, pPages: compressMaxPages + 1, pHasText: false),
      isFalse,
    );
    expect(
      worthCompressing(pBytes: 90 * vMega, pPages: compressMaxPages, pHasText: false),
      isTrue,
    );
  });

  test('la version allégée n\'est gardée que si elle gagne au moins 20 %', () {
    expect(keepCompressed(1000, 800), isTrue);
    expect(keepCompressed(1000, 801), isFalse);
    expect(keepCompressed(1000, 0), isFalse);
  });
}
