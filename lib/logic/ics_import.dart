/// Import d'un fichier agenda (.ics) : chaque événement qui revient tous les mois ou tous les ans
/// devient un entretien à son rythme, avec la prochaine date de l'agenda pour échéance. Un
/// événement unique n'a pas de rythme à suivre : il est compté et laissé de côté, comme ceux que
/// Jalon a lui-même exportés (reconnus à leur identifiant `@jalon`).
library;

import 'agenda.dart';
import 'due.dart';
import 'item.dart';

/// Un événement lu dans l'agenda.
class IcsEvent {
  const IcsEvent({required this.summary, required this.start, this.everyMonths, this.uid = ''});

  final String summary;
  final DateTime start;

  /// Rythme en mois (1 par mois, 12 par an, 3 pour un trimestre) ; null sans répétition suivie.
  final int? everyMonths;
  final String uid;

  bool get fromJalon => uid.endsWith('@jalon');
}

/// Lignes de l'agenda, une fois dépliées (une ligne qui commence par une espace prolonge la
/// précédente, RFC 5545).
List<String> unfoldIcs(String pText) {
  final rLines = <String>[];
  for (final vRaw in pText.replaceAll('\r\n', '\n').split('\n')) {
    if ((vRaw.startsWith(' ') || vRaw.startsWith('\t')) && rLines.isNotEmpty) {
      rLines.last += vRaw.substring(1);
    } else if (vRaw.isNotEmpty) {
      rLines.add(vRaw);
    }
  }

  return rLines;
}

/// Texte d'iCalendar sans ses échappements.
String unescapeIcsText(String pText) => pText
    .replaceAll(r'\n', '\n')
    .replaceAll(r'\N', '\n')
    .replaceAll(r'\,', ',')
    .replaceAll(r'\;', ';')
    .replaceAll(r'\\', r'\');

/// Jour d'un DTSTART (« 20261214 » ou « 20261214T090000Z ») ; null si illisible.
DateTime? icsDay(String pValue) {
  final vMatch = RegExp(r'^(\d{4})(\d{2})(\d{2})').firstMatch(pValue.trim());
  if (vMatch == null) {
    return null;
  }
  final vMonth = int.parse(vMatch.group(2)!);
  final vDay = int.parse(vMatch.group(3)!);
  if (vMonth < 1 || vMonth > 12 || vDay < 1 || vDay > 31) {
    return null;
  }

  return DateTime(int.parse(vMatch.group(1)!), vMonth, vDay);
}

/// Rythme en mois d'une règle RRULE : FREQ=MONTHLY ou YEARLY, avec INTERVAL ; null pour les autres
/// fréquences (jour, semaine) que Jalon ne suit pas.
int? icsEveryMonths(String pRule) {
  final vParts = {
    for (final vPart in pRule.split(';'))
      if (vPart.contains('=')) vPart.split('=').first.toUpperCase(): vPart.split('=').last,
  };
  final vInterval = int.tryParse(vParts['INTERVAL'] ?? '1') ?? 1;
  if (vInterval < 1) {
    return null;
  }

  return switch (vParts['FREQ']?.toUpperCase()) {
    'MONTHLY' => vInterval,
    'YEARLY' => 12 * vInterval,
    _ => null,
  };
}

/// Événements de l'agenda ; ceux sans titre ou sans date sont ignorés.
List<IcsEvent> parseIcs(String pText) {
  final rEvents = <IcsEvent>[];
  Map<String, String>? vCurrent;
  for (final vLine in unfoldIcs(pText)) {
    final vColon = vLine.indexOf(':');
    if (vColon < 0) {
      continue;
    }
    final vName = vLine.substring(0, vColon).split(';').first.toUpperCase();
    final vValue = vLine.substring(vColon + 1);
    if (vName == 'BEGIN' && vValue.trim().toUpperCase() == 'VEVENT') {
      vCurrent = {};
    } else if (vName == 'END' && vValue.trim().toUpperCase() == 'VEVENT') {
      final vEvent = vCurrent;
      vCurrent = null;
      final vSummary = unescapeIcsText(vEvent?['SUMMARY'] ?? '').trim();
      final vStart = icsDay(vEvent?['DTSTART'] ?? '');
      if (vSummary.isNotEmpty && vStart != null) {
        rEvents.add(
          IcsEvent(
            summary: vSummary,
            start: vStart,
            everyMonths: vEvent?['RRULE'] == null ? null : icsEveryMonths(vEvent!['RRULE']!),
            uid: vEvent?['UID']?.trim() ?? '',
          ),
        );
      }
    } else if (vCurrent != null) {
      vCurrent[vName] = vValue;
    }
  }

  return rEvents;
}

/// Ce que l'import ajouterait : un entretien par événement qui revient, et le compte de ce qui
/// est laissé de côté (événements uniques ou exportés par Jalon, noms déjà présents).
class IcsImport {
  const IcsImport({this.items = const [], this.skipped = 0});

  final List<JalonItem> items;
  final int skipped;
}

/// Prépare l'import : chaque événement qui revient devient un entretien dont le dernier passage
/// est placé un rythme avant sa prochaine date à partir de [pNow], pour que l'échéance tombe sur
/// celle de l'agenda. Un nom déjà pris par un élément (sans tenir compte des majuscules) est
/// laissé de côté pour ne pas créer de doublon.
IcsImport planIcsImport(
  List<IcsEvent> pEvents,
  List<JalonItem> pExisting,
  DateTime pNow,
  String Function() pNewId,
) {
  final vTaken = {for (final vItem in pExisting) vItem.name.trim().toLowerCase()};
  final vToday = DateTime(pNow.year, pNow.month, pNow.day);
  final rItems = <JalonItem>[];
  var rSkipped = 0;
  for (final vEvent in pEvents) {
    final vEvery = vEvent.everyMonths;
    if (vEvery == null || vEvent.fromJalon || !vTaken.add(vEvent.summary.toLowerCase())) {
      rSkipped++;
      continue;
    }
    var vNext = vEvent.start;
    for (var vStep = 1; vNext.isBefore(vToday); vStep++) {
      vNext = addMonths(vEvent.start, vEvery * vStep);
    }
    rItems.add(
      JalonItem(
        id: pNewId(),
        family: DueFamily.upkeep,
        name: vEvent.summary,
        everyMonths: vEvery,
        history: [DoneEntry(date: addMonths(vNext, -vEvery))],
      ),
    );
  }

  return IcsImport(items: rItems, skipped: rSkipped);
}
