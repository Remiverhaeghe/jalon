import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/reminder_pause.dart';

void main() {
  test('la pause couvre le jour choisi en entier, pas le lendemain', () {
    final vUntil = DateTime(2026, 12, 24);

    expect(isPausedAt(DateTime(2026, 12, 20, 9), vUntil), isTrue);
    expect(isPausedAt(DateTime(2026, 12, 24, 23, 59), vUntil), isTrue);
    expect(isPausedAt(DateTime(2026, 12, 25, 9), vUntil), isFalse);
  });

  test('sans pause, rien n\'est suspendu', () {
    expect(isPausedAt(DateTime(2026, 12, 20), null), isFalse);
  });
}
