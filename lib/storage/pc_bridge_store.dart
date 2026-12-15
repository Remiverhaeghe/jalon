import 'dart:io';

import '../logic/pc_bridge.dart';

/// Où vit le pont vers l'ordinateur : un fichier privé à l'appli, ou la mémoire. Il contient le
/// jeton du récepteur : il ne part dans aucune sauvegarde ni aucun échange.
abstract interface class PcBridgeStore {
  Future<PcBridge> load();

  Future<void> save(PcBridge pBridge);
}

class MemoryPcBridgeStore implements PcBridgeStore {
  MemoryPcBridgeStore([this.saved = const PcBridge()]);

  PcBridge saved;

  @override
  Future<PcBridge> load() async => saved;

  @override
  Future<void> save(PcBridge pBridge) async => saved = pBridge;
}

/// Fichier `pont-pc.json`, écrit à côté puis renommé : jamais de fichier à moitié écrit.
class FilePcBridgeStore implements PcBridgeStore {
  FilePcBridgeStore(this.file);

  final File file;

  @override
  Future<PcBridge> load() async =>
      await file.exists() ? parsePcBridge(await file.readAsString()) : const PcBridge();

  @override
  Future<void> save(PcBridge pBridge) async {
    await file.parent.create(recursive: true);
    final vTemp = File('${file.path}.tmp');
    await vTemp.writeAsString(pcBridgeJson(pBridge), flush: true);
    await vTemp.rename(file.path);
  }
}
