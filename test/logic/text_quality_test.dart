import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/text_quality.dart';

void main() {
  test('un texte court ou normal n\'est pas jugé sans espace', () {
    expect(looksSpaceless('RELEVEDECOMPTE'), isFalse);
    expect(looksSpaceless('mot ' * 100), isFalse);
  });

  test('un long texte sans espace est reconnu', () {
    expect(looksSpaceless('RELEVEDECOMPTE\n' * 30), isTrue);
    expect(looksSpaceless('${'A' * 150}\t${'B' * 150}'), isTrue);
    expect(looksSpaceless('${'A' * 100} ${'B' * 100}\u00A0${'C' * 100}'), isTrue);
  });
}
