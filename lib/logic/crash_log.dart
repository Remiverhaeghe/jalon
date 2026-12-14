/// Où le journal des plantages se range ; remplacé par une version en mémoire dans les tests.
abstract interface class CrashStore {
  Future<List<String>> load();

  Future<void> save(List<String> pLines);
}

/// Journal local des plantages : une ligne par erreur (date, type, premières lignes de la trace),
/// les plus anciennes écartées au-delà de [maxLines]. Le message de l'erreur n'est jamais gardé,
/// parce qu'il peut contenir une donnée de l'utilisateur. Rien n'est envoyé : l'utilisateur le
/// partage lui-même quand il le décide.
class CrashLog {
  CrashLog({this.store, this.maxLines = 200});

  final CrashStore? store;
  final int maxLines;
  final _lines = <String>[];

  List<String> get lines => List.unmodifiable(_lines);

  bool get isEmpty => _lines.isEmpty;

  /// Reprend ce qui était rangé.
  Future<void> load() async {
    final vSaved = await store?.load() ?? const <String>[];
    _lines
      ..clear()
      ..addAll(vSaved.length > maxLines ? vSaved.sublist(vSaved.length - maxLines) : vSaved);
  }

  /// Note une erreur ; l'écriture sur disque ne bloque jamais et ses échecs sont ignorés.
  void record(Object pError, StackTrace pStack, DateTime pNow) {
    final vFrames = [
      for (final vLine in pStack.toString().split('\n'))
        if (vLine.trim().isNotEmpty) _short(vLine.trim()),
    ].take(4).join(' / ');
    _lines.add('${pNow.toIso8601String()} | ${pError.runtimeType} | $vFrames');
    if (_lines.length > maxLines) {
      _lines.removeRange(0, _lines.length - maxLines);
    }
    store?.save(List.of(_lines)).catchError((Object _) {});
  }

  /// Le journal en texte, une erreur par ligne.
  String get text => _lines.join('\n');

  Future<void> clear() async {
    _lines.clear();
    await store?.save(const []);
  }

  String _short(String pLine) => pLine.length > 120 ? pLine.substring(0, 120) : pLine;
}
