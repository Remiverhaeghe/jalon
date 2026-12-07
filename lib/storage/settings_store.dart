import 'dart:convert';
import 'dart:io';

/// Réglages de l'appli (pour l'instant le thème), rangés à part des éléments : une sauvegarde
/// de données ne doit pas changer l'apparence.
abstract interface class SettingsStore {
  Future<Map<String, Object?>> load();

  Future<void> save(Map<String, Object?> pSettings);
}

/// Réglages dans `settings.json`, dans le dossier de l'appli.
class FileSettingsStore implements SettingsStore {
  FileSettingsStore(this.file);

  final File file;

  @override
  Future<Map<String, Object?>> load() async {
    if (!await file.exists()) {
      return {};
    }
    try {
      final vJson = jsonDecode(await file.readAsString());

      return vJson is Map<String, Object?> ? vJson : {};
    } on FormatException {
      return {};
    }
  }

  @override
  Future<void> save(Map<String, Object?> pSettings) async {
    final vTemp = File('${file.path}.tmp');
    await vTemp.writeAsString(jsonEncode(pSettings), flush: true);
    await vTemp.rename(file.path);
  }
}

/// Réglages en mémoire, pour les tests.
class MemorySettingsStore implements SettingsStore {
  MemorySettingsStore([Map<String, Object?> pSettings = const {}]) : saved = {...pSettings};

  Map<String, Object?> saved;

  @override
  Future<Map<String, Object?>> load() async => saved;

  @override
  Future<void> save(Map<String, Object?> pSettings) async {
    saved = {...pSettings};
  }
}
