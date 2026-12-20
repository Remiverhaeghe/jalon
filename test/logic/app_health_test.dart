import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/app_health.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/weekly_send.dart';

void main() {
  final vNow = DateTime(2026, 12, 20, 10);

  test('tout va bien quand rien ne manque', () {
    final vHealth = appHealth(
      [
        Paper(
          id: 'a',
          folderId: 'f',
          kind: PaperKind.payslip,
          period: DateTime(2026, 11),
          proof: 'a.jpg',
        ),
      ],
      WeeklySend(enabled: true, publicKey: 'cle', lastSent: DateTime(2026, 12, 18)),
      vNow,
    );

    expect(vHealth.needsAttention, isFalse);
    expect(vHealth.daysSinceSent, 2);
  });

  test('papiers sans fichier, à jeter, relevé sans banque et envoi en retard se comptent', () {
    final vHealth = appHealth(
      [
        Paper(id: 'a', folderId: 'f', kind: PaperKind.phoneBill, period: DateTime(2020, 3)),
        Paper(
          id: 'b',
          folderId: 'f',
          kind: PaperKind.bankStatement,
          period: DateTime(2026, 11),
          proof: 'b.pdf',
        ),
      ],
      WeeklySend(enabled: true, publicKey: 'cle', lastSent: DateTime(2026, 11, 1)),
      vNow,
    );

    expect(vHealth.papersWithoutFile, 1);
    expect(vHealth.papersPastRetention, 1);
    expect(vHealth.statementsWithoutBank, 1);
    expect(vHealth.daysSinceSent, 49);
    expect(vHealth.needsAttention, isTrue);
  });

  test('un envoi jamais fait ou daté du futur n\'a pas de jours, un envoi coupé ne compte pas', () {
    final vNever = appHealth(
      const <Paper>[],
      const WeeklySend(enabled: true, publicKey: 'c'),
      vNow,
    );
    final vFuture = appHealth(
      const <Paper>[],
      WeeklySend(enabled: true, publicKey: 'c', lastSent: DateTime(2027)),
      vNow,
    );
    final vOff = appHealth(const <Paper>[], const WeeklySend(), vNow);

    expect(vNever.daysSinceSent, isNull);
    expect(vNever.needsAttention, isTrue);
    expect(vFuture.daysSinceSent, isNull);
    expect(vOff.needsAttention, isFalse);
  });

  test('une ancienne version remplacée ne compte pas', () {
    final vHealth = appHealth(
      [
        Paper(
          id: 'a',
          folderId: 'f',
          kind: PaperKind.phoneBill,
          period: DateTime(2020, 3),
        ).withArchived(pArchived: true),
      ],
      const WeeklySend(),
      vNow,
    );

    expect(vHealth.papersWithoutFile, 0);
    expect(vHealth.papersPastRetention, 0);
  });
}
