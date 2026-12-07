import 'agenda.dart';
import 'item.dart';

/// Échéances au format iCalendar (.ics), à ouvrir dans l'agenda du téléphone. Chaque échéance est un
/// événement sur la journée entière. [pSummary] donne le titre, dans la langue de l'appli ; [pNow]
/// date l'export. L'échéance au kilomètre n'a pas de date : elle n'a pas sa place dans un agenda.
String exportIcs(Iterable<DueEvent> pEvents, DateTime pNow, String Function(DueEvent) pSummary) {
  final vLines = <String>[
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//Jalon//Echeances//FR',
    'CALSCALE:GREGORIAN',
  ];
  for (final vEvent in pEvents) {
    if (vEvent.kind == DueKind.mileage) {
      continue;
    }
    final vEnd = DateTime(vEvent.date.year, vEvent.date.month, vEvent.date.day + 1);
    vLines.addAll([
      'BEGIN:VEVENT',
      'UID:${vEvent.item.id}-${vEvent.kind.name}-${_day(vEvent.date)}@jalon',
      'DTSTAMP:${_stamp(pNow)}',
      'DTSTART;VALUE=DATE:${_day(vEvent.date)}',
      'DTEND;VALUE=DATE:${_day(vEnd)}',
      'SUMMARY:${escapeIcsText(pSummary(vEvent))}',
      'END:VEVENT',
    ]);
  }
  vLines.add('END:VCALENDAR');

  return '${vLines.map(foldIcsLine).join('\r\n')}\r\n';
}

/// Échappe un texte d'iCalendar : antislash, point-virgule, virgule et retour à la ligne.
String escapeIcsText(String pText) => pText
    .replaceAll(r'\', r'\\')
    .replaceAll(';', r'\;')
    .replaceAll(',', r'\,')
    .replaceAll('\r\n', r'\n')
    .replaceAll('\n', r'\n');

/// Coupe une ligne de plus de 75 caractères : la suite commence par une espace (RFC 5545).
String foldIcsLine(String pLine) {
  const vMax = 75;
  if (pLine.runes.length <= vMax) {
    return pLine;
  }
  final vRunes = pLine.runes.toList();
  final vParts = <String>[String.fromCharCodes(vRunes.sublist(0, vMax))];
  for (var vIndex = vMax; vIndex < vRunes.length; vIndex += vMax - 1) {
    final vEnd = vIndex + vMax - 1 > vRunes.length ? vRunes.length : vIndex + vMax - 1;
    vParts.add(' ${String.fromCharCodes(vRunes.sublist(vIndex, vEnd))}');
  }

  return vParts.join('\r\n');
}

String _day(DateTime pDate) => dateToJson(pDate).replaceAll('-', '');

String _stamp(DateTime pDate) {
  final vUtc = pDate.toUtc();
  String two(int pValue) => pValue.toString().padLeft(2, '0');

  return '${_day(vUtc)}T${two(vUtc.hour)}${two(vUtc.minute)}${two(vUtc.second)}Z';
}
