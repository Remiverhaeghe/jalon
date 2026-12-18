/// Journal de l'appli, comme le journal détaillé de Home : une ligne par chose tentée (rappels
/// programmés, sauvegarde, import, dépôt sur le PC, photo, empreinte), avec son sujet, pour
/// comprendre ce qui s'est passé sans brancher le téléphone. Jamais de nom d'élément, de montant,
/// d'adresse ni de message d'erreur brut : des nombres, des sujets et des types d'erreur.
library;

import 'crash_log.dart';

/// Une ligne du journal relue.
class ActivityEntry {
  const ActivityEntry({required this.at, required this.topic, required this.message});

  final DateTime at;
  final String topic;
  final String message;
}

/// Ligne écrite : `2026-12-18T10:04:05 | rappels | 12 rappels programmés`.
String activityLine(DateTime pAt, String pTopic, String pMessage) =>
    '${pAt.toIso8601String().split('.').first} | ${pTopic.trim()} | '
    '${pMessage.replaceAll('\n', ' ').trim()}';

/// Relit une ligne ; null pour une ligne abîmée.
ActivityEntry? parseActivityLine(String pLine) {
  final vParts = pLine.split(' | ');
  if (vParts.length < 3) {
    return null;
  }
  final vAt = DateTime.tryParse(vParts.first);
  if (vAt == null || vParts[1].isEmpty) {
    return null;
  }

  return ActivityEntry(at: vAt, topic: vParts[1], message: vParts.sublist(2).join(' | '));
}

class ActivityLog {
  ActivityLog({this.store, this.maxLines = 600, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  /// Journal de l'appli en cours ; un journal en mémoire tant que l'appli n'en a pas ouvert un.
  static ActivityLog current = ActivityLog();

  final CrashStore? store;
  final int maxLines;
  final DateTime Function() _clock;
  final _lines = <String>[];

  bool get isEmpty => _lines.isEmpty;

  String get text => _lines.join('\n');

  Future<void> load() async {
    final vSaved = await store?.load() ?? const <String>[];
    _lines
      ..clear()
      ..addAll(vSaved.length > maxLines ? vSaved.sublist(vSaved.length - maxLines) : vSaved);
  }

  /// Ajoute une ligne ; l'écriture sur disque ne bloque jamais et ses échecs sont ignorés.
  void note(String pTopic, String pMessage) {
    _lines.add(activityLine(_clock(), pTopic, pMessage));
    if (_lines.length > maxLines) {
      _lines.removeRange(0, _lines.length - maxLines);
    }
    store?.save(List.of(_lines)).catchError((Object _) {});
  }

  /// Lignes relues, la plus récente d'abord, d'un seul sujet quand [pTopic] est donné.
  List<ActivityEntry> entries({String? pTopic}) => [
    for (final vLine in _lines.reversed)
      if (parseActivityLine(vLine) case final vEntry?)
        if (pTopic == null || vEntry.topic == pTopic) vEntry,
  ];

  /// Sujets présents, dans l'ordre alphabétique.
  List<String> get topics =>
      {for (final vEntry in entries()) vEntry.topic}.toList()..sort();

  Future<void> clear() async {
    _lines.clear();
    await store?.save(const []);
  }
}

/// Note une ligne dans le journal de l'appli en cours.
void noteActivity(String pTopic, String pMessage) => ActivityLog.current.note(pTopic, pMessage);
