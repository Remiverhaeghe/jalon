import '../logic/pc_bridge.dart';

/// Port du récepteur de synchronisation (`tool/synchro/recevoir_synchro.py`).
const syncPort = 8766;

/// Échange de la dernière version chiffrée avec le PC ; remplacé par une fausse dans les tests.
abstract interface class SyncLink {
  /// Texte chiffré gardé par le PC, ou null quand il n'y en a pas encore.
  Future<String?> fetch(PcBridge pBridge);

  Future<void> store(PcBridge pBridge, String pSealed);
}
