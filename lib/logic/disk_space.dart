/// Ce que pèsent les données de l'appli et ce qu'il reste libre sur le disque du téléphone, en octets. Rien n'est
/// écrit dans un journal, aucun chemin n'est gardé.
library;

/// Niveau de l'espace libre : confortable, à surveiller (moins d'1 Go), critique (moins de 200 Mo).
enum DiskLevel { ok, low, critical }

class DiskSpace {
  const DiskSpace({required this.usedBytes, this.freeBytes});

  /// Ce que pèsent les données de l'appli (papiers, photos, réglages, journaux).
  final int usedBytes;

  /// Ce qui reste libre sur le disque ; null quand le téléphone ne le dit pas.
  final int? freeBytes;

  DiskLevel get level {
    final vFree = freeBytes;
    if (vFree == null || vFree >= _oneGiga) {
      return DiskLevel.ok;
    }

    return vFree >= 200 * _oneMega ? DiskLevel.low : DiskLevel.critical;
  }
}

const _oneMega = 1024 * 1024;
const _oneGiga = 1024 * _oneMega;

/// Ce que la mesure de l'espace doit savoir faire ; remplacée par une fausse dans les tests.
abstract class DiskProbe {
  /// La sonde de l'appli, posée au démarrage ; null tant qu'aucune n'est posée (version web).
  static DiskProbe? current;

  Future<DiskSpace> read();
}

/// Le nombre d'octets libres dans la sortie de `df -k` : la colonne « disponible » de la dernière
/// ligne. Null quand la sortie n'a pas la forme attendue.
int? parseDfFreeBytes(String pOutput) {
  final vLines = pOutput.trim().split('\n').where((pLine) => pLine.trim().isNotEmpty).toList();
  if (vLines.length < 2) {
    return null;
  }
  // Un nom de système de fichiers long peut passer à la ligne : on prend les colonnes de la fin
  final vColumns = vLines.skip(1).join(' ').trim().split(RegExp(r'\s+'));
  if (vColumns.length < 4) {
    return null;
  }
  final vAvailable = int.tryParse(vColumns[vColumns.length >= 6 ? vColumns.length - 3 : 3]);

  return vAvailable == null || vAvailable < 0 ? null : vAvailable * 1024;
}
