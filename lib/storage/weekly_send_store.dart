import 'dart:io';

import '../logic/weekly_send.dart';

/// Où vit le réglage de l'envoi hebdomadaire : un fichier privé à l'appli, ou la mémoire. Il ne
/// contient que la clé publique ; il ne part dans aucune sauvegarde.
abstract interface class WeeklySendStore {
  Future<WeeklySend> load();

  Future<void> save(WeeklySend pSend);
}

class MemoryWeeklySendStore implements WeeklySendStore {
  MemoryWeeklySendStore([this.saved = const WeeklySend()]);

  WeeklySend saved;

  @override
  Future<WeeklySend> load() async => saved;

  @override
  Future<void> save(WeeklySend pSend) async => saved = pSend;
}

/// Fichier `envoi-semaine.json`, écrit à côté puis renommé.
class FileWeeklySendStore implements WeeklySendStore {
  FileWeeklySendStore(this.file);

  final File file;

  @override
  Future<WeeklySend> load() async =>
      await file.exists() ? parseWeeklySend(await file.readAsString()) : const WeeklySend();

  @override
  Future<void> save(WeeklySend pSend) async {
    await file.parent.create(recursive: true);
    final vTemp = File('${file.path}.tmp');
    await vTemp.writeAsString(weeklySendJson(pSend), flush: true);
    await vTemp.rename(file.path);
  }
}
