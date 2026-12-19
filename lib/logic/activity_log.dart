/// Journal de l'appli, comme le journal détaillé de Home : une ligne par chose tentée (rappels
/// programmés, sauvegarde, import, dépôt sur le PC, photo, empreinte), avec son sujet, pour
/// comprendre ce qui s'est passé sans brancher le téléphone. Jamais de nom d'élément, de montant,
/// d'adresse ni de message d'erreur brut : des nombres, des sujets et des types d'erreur.
library;

import 'crash_log.dart';

/// Gravité d'une ligne : une information, un avertissement ou une erreur.
enum LogLevel { info, warning, error }

const _levelTags = {LogLevel.warning: '[avert] ', LogLevel.error: '[erreur] '};

/// Une ligne du journal relue.
class ActivityEntry {
  const ActivityEntry({
    required this.at,
    required this.topic,
    required this.message,
    this.level = LogLevel.info,
  });

  final DateTime at;
  final String topic;
  final String message;
  final LogLevel level;
}

/// Ligne écrite : `2026-12-18T10:04:05 | rappels | 12 rappels programmés`. Un avertissement ou une
/// erreur commence son message par `[avert]` ou `[erreur]`.
String activityLine(
  DateTime pAt,
  String pTopic,
  String pMessage, {
  LogLevel pLevel = LogLevel.info,
}) =>
    '${pAt.toIso8601String().split('.').first} | ${pTopic.trim()} | '
    '${_levelTags[pLevel] ?? ''}${pMessage.replaceAll('\n', ' ').trim()}';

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

  var vMessage = vParts.sublist(2).join(' | ');
  var vLevel = LogLevel.info;
  for (final vTag in _levelTags.entries) {
    if (vMessage.startsWith(vTag.value)) {
      vLevel = vTag.key;
      vMessage = vMessage.substring(vTag.value.length);
    }
  }

  return ActivityEntry(at: vAt, topic: vParts[1], message: vMessage, level: vLevel);
}

class ActivityLog {
  ActivityLog({this.store, this.maxLines = 600, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  /// Journal de l'appli en cours ; un journal en mémoire tant que l'appli n'en a pas ouvert un.
  static ActivityLog current = ActivityLog();

  /// Vrai quand l'utilisateur a demandé le journal détaillé : les lignes très fines sont notées.
  static bool detailed = false;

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
  void note(String pTopic, String pMessage, {LogLevel pLevel = LogLevel.info}) {
    _lines.add(activityLine(_clock(), pTopic, pMessage, pLevel: pLevel));
    if (_lines.length > maxLines) {
      _lines.removeRange(0, _lines.length - maxLines);
    }
    store?.save(List.of(_lines)).catchError((Object _) {});
  }

  /// Lignes relues, la plus récente d'abord, d'un seul sujet quand [pTopic] est donné.
  List<ActivityEntry> entries({String? pTopic, bool pProblemsOnly = false}) => [
    for (final vLine in _lines.reversed)
      if (parseActivityLine(vLine) case final vEntry?)
        if ((pTopic == null || vEntry.topic == pTopic) &&
            (!pProblemsOnly || vEntry.level != LogLevel.info))
          vEntry,
  ];

  /// Avertissements et erreurs des [pDays] derniers jours avant [pNow].
  int recentProblems(DateTime pNow, {int pDays = 2}) => [
    for (final vEntry in entries(pProblemsOnly: true))
      if (pNow.difference(vEntry.at) < Duration(days: pDays)) vEntry,
  ].length;

  /// Vrai quand la dernière fois que l'appli a quitté l'écran, elle est passée en arrière-plan : un
  /// journal sans ce passage a été coupé net (appli tuée, plantage, batterie). Vrai pour un
  /// journal vide.
  bool get endedCleanly {
    for (final vEntry in entries()) {
      if (vEntry.topic == 'ecrans' && vEntry.message.startsWith('Appli : ')) {
        return const {'paused', 'detached', 'hidden'}.contains(vEntry.message.substring(8));
      }
    }

    return true;
  }

  int _spans = 0;

  /// Démarre une action suivie : toutes ses lignes portent le même numéro `#n`, et sa fin dit
  /// combien de temps elle a pris.
  LogSpan span(String pTopic, String pLabel) {
    _spans++;
    final vSpan = LogSpan._(this, pTopic, _spans, _clock());
    vSpan.note('début : $pLabel');

    return vSpan;
  }

  /// Sujets présents, dans l'ordre alphabétique.
  List<String> get topics => {for (final vEntry in entries()) vEntry.topic}.toList()..sort();

  Future<void> clear() async {
    _lines.clear();
    await store?.save(const []);
  }
}

/// Une action suivie du début à la fin, dont les lignes se retrouvent par leur numéro.
class LogSpan {
  LogSpan._(this._log, this.topic, this.id, this._start);

  final ActivityLog _log;
  final String topic;
  final int id;
  final DateTime _start;

  void note(String pMessage, {LogLevel pLevel = LogLevel.info}) =>
      _log.note(topic, '#$id $pMessage', pLevel: pLevel);

  /// Termine l'action en notant sa durée en millisecondes.
  void end(String pMessage, {LogLevel pLevel = LogLevel.info}) {
    final vMs = _log._clock().difference(_start).inMilliseconds;
    note('$pMessage ($vMs ms)', pLevel: pLevel);
  }
}

/// Note une ligne dans le journal de l'appli en cours.
void noteActivity(String pTopic, String pMessage, {LogLevel pLevel = LogLevel.info}) =>
    ActivityLog.current.note(pTopic, pMessage, pLevel: pLevel);

/// Note une ligne très fine, seulement quand le journal détaillé est activé.
void noteDetail(String pTopic, String pMessage) {
  if (ActivityLog.detailed) {
    ActivityLog.current.note(pTopic, 'détail : $pMessage');
  }
}

/// Début d'une action suivie dans le journal de l'appli en cours.
LogSpan startSpan(String pTopic, String pLabel) => ActivityLog.current.span(pTopic, pLabel);
