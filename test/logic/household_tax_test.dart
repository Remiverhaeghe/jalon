import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/household_tax.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/rental_reminder.dart';

void main() {
  test('le calendrier de 2026 reprend les dates publiées', () {
    final vEvents = taxCalendar(2026, DeclarationZone.third);
    String vLine(TaxEvent pEvent) =>
        '${pEvent.kind.name}${pEvent.part ?? ''} ${pEvent.date.month}/${pEvent.date.day}';

    expect(vEvents.map(vLine), [
      'declaration 6/4',
      'incomeNotice 7/24',
      'propertyNotice 8/27',
      'incomeBalance1 9/25',
      'propertyDeadline 10/20',
      'incomeBalance2 10/26',
      'incomeBalance3 11/25',
      'incomeBalance4 12/28',
    ]);
  });

  test('une date tombée un week-end passe au lundi', () {
    // Le 24 juillet 2027 est un samedi
    final vNotice = taxCalendar(
      2027,
      DeclarationZone.first,
    ).firstWhere((pEvent) => pEvent.kind == TaxEventKind.incomeNotice);

    expect(vNotice.date, DateTime(2027, 7, 26));
  });

  test('la prochaine date suit aujourd\'hui, puis passe à l\'année suivante', () {
    expect(
      nextTaxEvent(DateTime(2026, 10, 20, 9), DeclarationZone.first).kind,
      TaxEventKind.propertyDeadline,
    );
    final vNext = nextTaxEvent(DateTime(2026, 12, 29), DeclarationZone.first);
    expect(vNext.kind, TaxEventKind.declaration);
    expect(vNext.date.year, 2027);
  });

  test('l\'avis manquant ne se signale qu\'après sa parution', () {
    const vFolders = [
      PaperFolder(id: 'a', name: 'Paul Fictif'),
      PaperFolder(id: 'b', name: 'Marie Exemple'),
    ];
    final vPapers = [
      Paper(id: 'p', folderId: 'b', kind: PaperKind.taxNotice, period: DateTime(2026)),
      Paper(id: 'q', folderId: 'a', kind: PaperKind.taxNotice, period: DateTime(2025)),
    ];

    expect(
      missingTaxNotices(vFolders, vPapers, DateTime(2026, 7, 1), DeclarationZone.first),
      isEmpty,
    );
    expect(
      missingTaxNotices(
        vFolders,
        vPapers,
        DateTime(2026, 9, 1),
        DeclarationZone.first,
      ).map((pF) => pF.id),
      ['a'],
    );
  });
}
