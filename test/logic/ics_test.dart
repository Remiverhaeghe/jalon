import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/agenda.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/ics.dart';
import 'package:jalon/logic/item.dart';

import '../support/fakes.dart';

void main() {
  String summary(DueEvent pEvent) => '${pEvent.item.name} : ${pEvent.kind.name}';

  test('un événement sur la journée entière par échéance, avec fins de ligne CRLF', () {
    final vEvents = dueEvents([sampleSubscription()], fixedNow);

    final vIcs = exportIcs(vEvents, DateTime.utc(2026, 12, 6, 10, 5, 9), summary);

    expect(vIcs, startsWith('BEGIN:VCALENDAR\r\nVERSION:2.0\r\n'));
    expect(vIcs, endsWith('END:VCALENDAR\r\n'));
    expect(vIcs, contains('UID:a-renewal-20261220@jalon\r\n'));
    expect(vIcs, contains('DTSTAMP:20261206T100509Z\r\n'));
    expect(vIcs, contains('DTSTART;VALUE=DATE:20261220\r\n'));
    expect(vIcs, contains('DTEND;VALUE=DATE:20261221\r\n'));
    expect(vIcs, contains('SUMMARY:Streaming test : renewal\r\n'));
    expect('BEGIN:VEVENT'.allMatches(vIcs), hasLength(1));
  });

  test('la fin d\'un mois se prolonge sur le mois suivant', () {
    final vEvent = DueEvent(
      item: sampleSubscription(),
      kind: DueKind.renewal,
      date: DateTime(2026, 12, 31),
    );

    expect(exportIcs([vEvent], fixedNow, summary), contains('DTEND;VALUE=DATE:20270101'));
  });

  test('l\'échéance au kilomètre n\'a pas de date et reste hors de l\'agenda', () {
    final vEvent = DueEvent(
      item: sampleUpkeep(pEveryKm: 15000),
      kind: DueKind.mileage,
      date: DateTime(2026, 12, 6),
    );

    expect(exportIcs([vEvent], fixedNow, summary), isNot(contains('BEGIN:VEVENT')));
  });

  test('un agenda sans échéance reste un fichier valide', () {
    final vIcs = exportIcs(const [], fixedNow, summary);

    expect(
      vIcs,
      'BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//Jalon//Echeances//FR\r\nCALSCALE:GREGORIAN\r\nEND:VCALENDAR\r\n',
    );
  });

  test('escapeIcsText protège antislash, point-virgule, virgule et retour à la ligne', () {
    expect(
      escapeIcsText(
        r'a\b;c,d'
        '\n'
        'e',
      ),
      r'a\\b\;c\,d\ne',
    );
  });

  test('un nom à virgule est échappé dans le titre', () {
    final vEvent = DueEvent(
      item: sampleSubscription(pName: 'Eau, gaz; élec'),
      kind: DueKind.renewal,
      date: DateTime(2026, 12, 20),
    );

    expect(exportIcs([vEvent], fixedNow, summary), contains(r'SUMMARY:Eau\, gaz\; élec : renewal'));
  });

  test('foldIcsLine coupe à 75 caractères et reprend par une espace', () {
    final vLong = 'SUMMARY:${'é' * 150}';

    final vFolded = foldIcsLine(vLong);
    final vParts = vFolded.split('\r\n');

    expect(vParts.first.runes.length, 75);
    expect(
      vParts.skip(1).every((pPart) => pPart.startsWith(' ') && pPart.runes.length <= 75),
      isTrue,
    );
    expect(vParts.map((pPart) => pPart.trimLeft()).join(), vLong);
    expect(foldIcsLine('court'), 'court');
  });
}
