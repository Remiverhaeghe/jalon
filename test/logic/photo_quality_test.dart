import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/photo_quality.dart';

void main() {
  test('une lecture absente ou courte est à refaire, une longue non', () {
    expect(needsEnhancement(null), isTrue);
    expect(needsEnhancement('Bulletin de paie'), isTrue);
    expect(needsEnhancement('mot ' * 60), isFalse);
  });

  test('on garde la lecture la plus fournie, la première à égalité', () {
    expect(betterReading(null, 'abc'), 'abc');
    expect(betterReading('abcd', 'abc'), 'abcd');
    expect(betterReading('abc', 'xyz'), 'abc');
    expect(betterReading(null, null), isNull);
  });
}
