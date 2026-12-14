import 'dart:io';

import '../logic/crash_log.dart';

/// Journal des plantages dans `plantages.txt`, dans le dossier de l'appli.
class FileCrashStore implements CrashStore {
  FileCrashStore(this.file);

  final File file;

  @override
  Future<List<String>> load() async {
    if (!await file.exists()) {
      return const [];
    }

    return (await file.readAsLines()).where((pLine) => pLine.isNotEmpty).toList();
  }

  @override
  Future<void> save(List<String> pLines) => file.writeAsString(pLines.join('\n'), flush: true);
}

/// Journal en mémoire, pour les tests.
class MemoryCrashStore implements CrashStore {
  MemoryCrashStore([List<String> pLines = const []]) : saved = [...pLines];

  List<String> saved;

  @override
  Future<List<String>> load() async => saved;

  @override
  Future<void> save(List<String> pLines) async => saved = [...pLines];
}
