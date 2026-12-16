import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/agenda.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/ics.dart';
import 'package:jalon/logic/ics_import.dart';
import 'package:jalon/logic/item.dart';

void main() {
  test('les lignes pliées se déplient et les textes perdent leurs échappements', () {
    expect(unfoldIcs('SUMMARY:Contrôle\r\n  technique\r\nEND:VEVENT'), [
      'SUMMARY:Contrôle technique',
      'END:VEVENT',
    ]);
    expect(
      unescapeIcsText(r'Eau\, gaz\; électricité\\ et\nplus'),
      'Eau, gaz; électricité\\ et\nplus',
    );
    expect(unescapeIcsText(foldIcsLine(escapeIcsText('a,b'))), 'a,b');
  });

  test('le jour et le rythme se lisent', () {
    expect(icsDay('20261214'), DateTime(2026, 12, 14));
    expect(icsDay('20261214T090000Z'), DateTime(2026, 12, 14));
    expect(icsDay('2026-12'), isNull);
    expect(icsDay('20261314'), isNull);
    expect(icsEveryMonths('FREQ=MONTHLY'), 1);
    expect(icsEveryMonths('FREQ=MONTHLY;INTERVAL=3'), 3);
    expect(icsEveryMonths('freq=yearly;interval=2'), 24);
    expect(icsEveryMonths('FREQ=WEEKLY'), isNull);
    expect(icsEveryMonths('FREQ=MONTHLY;INTERVAL=0'), isNull);
  });

  test('les événements se lisent, ceux sans titre ou sans date sont ignorés', () {
    final vEvents = parseIcs(
      'BEGIN:VCALENDAR\r\n'
      'BEGIN:VEVENT\r\nUID:a@ailleurs\r\nSUMMARY:Ramonage\r\nDTSTART;VALUE=DATE:20250915\r\n'
      'RRULE:FREQ=YEARLY\r\nEND:VEVENT\r\n'
      'BEGIN:VEVENT\r\nSUMMARY:Sans date\r\nEND:VEVENT\r\n'
      'BEGIN:VEVENT\r\nDTSTART:20260101\r\nEND:VEVENT\r\n'
      'BEGIN:VEVENT\r\nUID:x@jalon\r\nSUMMARY:Exporté\r\nDTSTART:20260101\r\nEND:VEVENT\r\n'
      'ligne sans deux-points\r\n'
      'END:VCALENDAR\r\n',
    );

    expect(vEvents.map((pEvent) => pEvent.summary), ['Ramonage', 'Exporté']);
    expect(vEvents.first.everyMonths, 12);
    expect(vEvents.first.fromJalon, isFalse);
    expect(vEvents.last.fromJalon, isTrue);
  });

  test('l\'import tombe sur la prochaine date et laisse de côté uniques, doublons et Jalon', () {
    final vEvents = [
      IcsEvent(summary: 'Ramonage', start: DateTime(2025, 9, 15), everyMonths: 12),
      IcsEvent(summary: 'Filtre', start: DateTime(2026, 12, 20), everyMonths: 1),
      IcsEvent(summary: 'Unique', start: DateTime(2026, 12, 20)),
      IcsEvent(summary: 'Exporté', start: DateTime(2026, 12, 20), everyMonths: 1, uid: 'x@jalon'),
      IcsEvent(summary: 'chaudière', start: DateTime(2026, 1, 1), everyMonths: 12),
    ];
    var vNext = 0;

    final vPlan = planIcsImport(
      vEvents,
      const [JalonItem(id: 'c', family: DueFamily.upkeep, name: 'Chaudière')],
      DateTime(2026, 12, 6),
      () => 'n${vNext++}',
    );

    expect(vPlan.items.map((pItem) => pItem.name), ['Ramonage', 'Filtre']);
    expect(vPlan.skipped, 3);
    expect(nextMaintenance(vPlan.items.first), DateTime(2027, 9, 15));
    expect(nextMaintenance(vPlan.items.last), DateTime(2026, 12, 20));
    expect(vPlan.items.first.id, 'n0');
  });
}
