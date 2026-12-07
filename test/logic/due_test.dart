import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';

void main() {
  group('daysUntil', () {
    final vNow = DateTime(2026, 12, 6, 19, 30);

    test('le jour même, zéro, quelle que soit l\'heure', () {
      expect(daysUntil(DateTime(2026, 12, 6), vNow), 0);
      expect(daysUntil(DateTime(2026, 12, 6, 23, 59), vNow), 0);
    });

    test('avant la date, le nombre de jours restants', () {
      expect(daysUntil(DateTime(2026, 12, 12), vNow), 6);
      expect(daysUntil(DateTime(2027, 1, 2), vNow), 27);
    });

    test('après la date, un nombre négatif', () {
      expect(daysUntil(DateTime(2026, 12, 4), vNow), -2);
    });

    test('une échéance de demain à minuit est à un jour, pas à zéro', () {
      expect(daysUntil(DateTime(2026, 12, 7, 0, 5), DateTime(2026, 12, 6, 23, 55)), 1);
    });
  });

  group('wheelFraction', () {
    test('aujourd\'hui est en haut du cadran', () {
      expect(wheelFraction(0), 0);
    });

    test('la moitié de la fenêtre tombe en bas', () {
      expect(wheelFraction(30), 0.5);
    });

    test('la fin de la fenêtre est incluse', () {
      expect(wheelFraction(60), 1);
    });

    test('un retard ou une échéance trop lointaine n\'a pas de place', () {
      expect(wheelFraction(-1), isNull);
      expect(wheelFraction(61), isNull);
    });

    test('la fenêtre se règle', () {
      expect(wheelFraction(15, pSpan: 30), 0.5);
    });
  });
}
