import 'dart:convert';
import 'dart:io';

import '../logic/papers.dart';
import '../logic/identity_documents.dart';

/// Tout ce que l'appli sait des papiers : dossiers, papiers attendus, papiers en main, à-faire.
class PaperData {
  const PaperData({
    this.folders = const [],
    this.rules = const [],
    this.papers = const [],
    this.todos = const [],
    this.identities = const [],
  });

  final List<PaperFolder> folders;
  final List<PaperRule> rules;
  final List<Paper> papers;
  final List<PaperTodo> todos;

  /// Pièces d'identité des dossiers, avec leur fin de validité.
  final List<IdentityDocument> identities;

  Map<String, Object?> toJson() => {
    'v': 1,
    'folders': [for (final vItem in folders) vItem.toJson()],
    'rules': [for (final vItem in rules) vItem.toJson()],
    'papers': [for (final vItem in papers) vItem.toJson()],
    'todos': [for (final vItem in todos) vItem.toJson()],
    'identities': [for (final vItem in identities) vItem.toJson()],
  };

  /// Relit un contenu ; ce qui est abîmé est laissé de côté, le reste est gardé.
  static PaperData fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return const PaperData();
    }
    List<T> read<T>(String pKey, T? Function(Object?) pParse) {
      final vRaw = pJson[pKey];

      return [
        if (vRaw is List<Object?>)
          for (final vItem in vRaw)
            if (pParse(vItem) case final T vParsed) vParsed,
      ];
    }

    return PaperData(
      folders: read('folders', PaperFolder.fromJson),
      rules: read('rules', PaperRule.fromJson),
      papers: read('papers', Paper.fromJson),
      todos: read('todos', PaperTodo.fromJson),
      identities: read('identities', IdentityDocument.fromJson),
    );
  }
}

/// Texte d'un contenu de papiers, et lecture à partir d'un texte ; lève [FormatException] quand ce
/// n'est pas du JSON.
String encodePapers(PaperData pData) => jsonEncode(pData.toJson());

PaperData decodePapers(String pText) => PaperData.fromJson(jsonDecode(pText));

/// Rangement des papiers ; remplacé par une version en mémoire dans les tests.
abstract interface class PaperStore {
  Future<PaperData> load();

  Future<void> save(PaperData pData);
}

/// Papiers dans `papiers.json`, dans le dossier de l'appli.
class FilePaperStore implements PaperStore {
  FilePaperStore(this.file);

  final File file;

  @override
  Future<PaperData> load() async {
    if (!await file.exists()) {
      return const PaperData();
    }
    try {
      return decodePapers(await file.readAsString());
    } on FormatException {
      // Un fichier abîmé est mis de côté plutôt qu'écrasé à la prochaine sauvegarde
      await file.rename('${file.path}.abime');

      return const PaperData();
    }
  }

  @override
  Future<void> save(PaperData pData) async {
    final vTemp = File('${file.path}.tmp');
    await vTemp.writeAsString(encodePapers(pData), flush: true);
    await vTemp.rename(file.path);
  }
}

/// Papiers en mémoire, pour les tests.
class MemoryPaperStore implements PaperStore {
  MemoryPaperStore([this.saved = const PaperData()]);

  PaperData saved;

  @override
  Future<PaperData> load() async => saved;

  @override
  Future<void> save(PaperData pData) async {
    saved = pData;
  }
}
