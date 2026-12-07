import 'dart:convert';
import 'dart:io';

/// Rangement des données du widget ; remplacé par une version en mémoire dans les tests.
abstract interface class WidgetStore {
  Future<void> write(Map<String, Object?> pPayload);
}

/// Écrit `widget.json` dans le dossier de l'appli, là où le widget Android le lit.
class FileWidgetStore implements WidgetStore {
  FileWidgetStore(this.file);

  final File file;

  @override
  Future<void> write(Map<String, Object?> pPayload) async {
    final vTemp = File('${file.path}.tmp');
    await vTemp.writeAsString(jsonEncode(pPayload), flush: true);
    await vTemp.rename(file.path);
  }
}

/// Rangement en mémoire, pour les tests.
class MemoryWidgetStore implements WidgetStore {
  Map<String, Object?>? last;

  var writes = 0;

  @override
  Future<void> write(Map<String, Object?> pPayload) async {
    last = pPayload;
    writes++;
  }
}
