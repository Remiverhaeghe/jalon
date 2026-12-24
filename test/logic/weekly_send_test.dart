import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/weekly_send.dart';

void main() {
  final vNow = DateTime(2026, 12, 18, 10);
  const vOn = WeeklySend(enabled: true, publicKey: 'cle-publique');

  group('envoi hebdomadaire', () {
    test('rien ne part tant que l\'envoi n\'est pas actif ou sans clé publique', () {
      expect(weeklySendDue(const WeeklySend(), vNow), isFalse);
      expect(weeklySendDue(const WeeklySend(enabled: true), vNow), isFalse);
      expect(weeklySendDue(const WeeklySend(publicKey: 'x'), vNow), isFalse);
    });

    test('un premier envoi est dû tout de suite', () {
      expect(weeklySendDue(vOn, vNow), isTrue);
    });

    test('le suivant est dû après sept jours, pas avant', () {
      expect(weeklySendDue(vOn.copyWith(lastSent: DateTime(2026, 12, 12, 11)), vNow), isFalse);
      expect(weeklySendDue(vOn.copyWith(lastSent: DateTime(2026, 12, 11, 10)), vNow), isTrue);
      expect(weeklySendDue(vOn.copyWith(lastSent: DateTime(2026, 11, 1)), vNow), isTrue);
    });

    test('une date de dernier envoi dans le futur est refaite', () {
      expect(weeklySendDue(vOn.copyWith(lastSent: DateTime(2027, 1, 1)), vNow), isTrue);
    });

    test('le réglage s\'écrit et se relit, un fichier abîmé le laisse éteint', () {
      final vBack = parseWeeklySend(
        weeklySendJson(vOn.copyWith(lastSent: DateTime(2026, 12, 11, 8, 30))),
      );

      expect(vBack.enabled, isTrue);
      expect(vBack.publicKey, 'cle-publique');
      expect(vBack.lastSent, DateTime(2026, 12, 11, 8, 30));
      expect(parseWeeklySend('pas du json').isReady, isFalse);
      expect(parseWeeklySend('[1]').isReady, isFalse);
      expect(parseWeeklySend('{"enabled":true,"lastSent":"n"}').lastSent, isNull);
    });

    test('l\'envoi est signalé en retard à trois semaines, jamais avant ni sans envoi fait', () {
      expect(weeklySendLateBy(vOn.copyWith(lastSent: DateTime(2026, 11, 27)), vNow), 21);
      expect(weeklySendLateBy(vOn.copyWith(lastSent: DateTime(2026, 11, 28)), vNow), isNull);
      expect(weeklySendLateBy(vOn, vNow), isNull);
      expect(weeklySendLateBy(WeeklySend(lastSent: DateTime(2026)), vNow), isNull);
      expect(weeklySendLateBy(vOn.copyWith(lastSent: DateTime(2027, 1, 1)), vNow), isNull);
    });
  });

  group('niveau de l\'envoi', () {
    final vNow = DateTime(2026, 12, 18);
    const vOn = WeeklySend(enabled: true, publicKey: 'cle');

    test('rien à dire quand l\'envoi n\'est pas prêt', () {
      expect(sendLevelOf(const WeeklySend(), vNow), isNull);
    });

    test('à jour, en retard, silencieux selon l\'âge du dernier envoi', () {
      expect(sendLevelOf(vOn.copyWith(lastSent: DateTime(2026, 12, 12)), vNow), SendLevel.fresh);
      expect(sendLevelOf(vOn.copyWith(lastSent: DateTime(2026, 12, 11)), vNow), SendLevel.late);
      expect(sendLevelOf(vOn.copyWith(lastSent: DateTime(2026, 11, 28)), vNow), SendLevel.late);
      expect(sendLevelOf(vOn.copyWith(lastSent: DateTime(2026, 11, 27)), vNow), SendLevel.silent);
    });

    test('jamais envoyé ou date dans le futur : en retard', () {
      expect(sendLevelOf(vOn, vNow), SendLevel.late);
      expect(sendLevelOf(vOn.copyWith(lastSent: DateTime(2027)), vNow), SendLevel.late);
    });
  });

  group('niveau de la dernière récupération', () {
    final vNow = DateTime(2026, 12, 18);

    test('rien tant qu\'il n\'y a pas eu de récupération', () {
      expect(fetchLevelOf(null, vNow), isNull);
    });

    test('à jour, en retard, silencieux selon l\'âge', () {
      expect(fetchLevelOf(DateTime(2026, 12, 12), vNow), SendLevel.fresh);
      expect(fetchLevelOf(DateTime(2026, 12, 11), vNow), SendLevel.late);
      expect(fetchLevelOf(DateTime(2026, 11, 27), vNow), SendLevel.silent);
      expect(fetchLevelOf(DateTime(2027), vNow), SendLevel.late);
    });
  });
}
