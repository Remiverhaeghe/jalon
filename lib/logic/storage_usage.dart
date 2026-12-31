/// Place prise par les papiers gardés sur le téléphone : total, répartition par type, plus gros
/// fichiers et part qu'on peut ranger. Un voyant dit s'il est temps d'alléger. Aucun nom de fichier
/// ni contenu n'est écrit dans un journal.
library;

import 'papers.dart';
import 'retention.dart';

/// Seuils du voyant, en octets : orange à partir de 1 Go, rouge à partir de 2 Go.
const storageWarnBytes = 1024 * 1024 * 1024;
const storageAlertBytes = 2 * storageWarnBytes;

enum StorageLevel { good, warn, bad }

StorageLevel storageLevel(int pBytes) => pBytes >= storageAlertBytes
    ? StorageLevel.bad
    : pBytes >= storageWarnBytes
    ? StorageLevel.warn
    : StorageLevel.good;

/// Un papier et la place qu'il prend.
class StorageEntry {
  const StorageEntry(this.paper, this.bytes);

  final Paper paper;
  final int bytes;
}

class StorageReport {
  const StorageReport({
    required this.totalBytes,
    required this.byKind,
    required this.biggest,
    required this.pastRetention,
    required this.pastRetentionBytes,
  });

  final int totalBytes;

  /// Octets par sorte de papier, du plus lourd au plus léger.
  final List<(PaperKind, int)> byKind;

  /// Les plus gros fichiers, du plus lourd au plus léger.
  final List<StorageEntry> biggest;

  /// Papiers dont le délai de conservation est passé, avec la place qu'ils libéreraient.
  final int pastRetention;
  final int pastRetentionBytes;

  StorageLevel get level => storageLevel(totalBytes);
}

/// Le bilan de [pEntries] au jour [pNow] ; [pTop] fichiers au plus dans la liste des plus gros.
StorageReport storageReport(List<StorageEntry> pEntries, DateTime pNow, {int pTop = 10}) {
  final vKinds = <PaperKind, int>{};
  var vTotal = 0;
  var vOldCount = 0;
  var vOldBytes = 0;
  for (final vEntry in pEntries) {
    vTotal += vEntry.bytes;
    vKinds[vEntry.paper.kind] = (vKinds[vEntry.paper.kind] ?? 0) + vEntry.bytes;
    if (isPastRetention(vEntry.paper, pNow)) {
      vOldCount++;
      vOldBytes += vEntry.bytes;
    }
  }
  final vBiggest = [...pEntries]..sort((pA, pB) => pB.bytes.compareTo(pA.bytes));

  return StorageReport(
    totalBytes: vTotal,
    byKind: vKinds.entries.map((pOne) => (pOne.key, pOne.value)).toList()
      ..sort((pA, pB) => pB.$2.compareTo(pA.$2)),
    biggest: vBiggest.take(pTop).toList(),
    pastRetention: vOldCount,
    pastRetentionBytes: vOldBytes,
  );
}

/// Une taille lisible : « 850 Ko », « 1,2 Go » (virgule en français, point en anglais).
String formatBytes(int pBytes, {String pLanguage = 'fr'}) {
  final vFrench = pLanguage == 'fr';
  String number(double pValue, int pDecimals) {
    final vText = pValue.toStringAsFixed(pDecimals);

    return vFrench ? vText.replaceFirst('.', ',') : vText;
  }

  final vUnits = vFrench ? const ['o', 'Ko', 'Mo', 'Go'] : const ['B', 'KB', 'MB', 'GB'];
  if (pBytes < 1024) {
    return '$pBytes ${vUnits[0]}';
  }
  var vValue = pBytes / 1024;
  var vUnit = 1;
  while (vValue >= 1024 && vUnit < 3) {
    vValue /= 1024;
    vUnit++;
  }

  return '${number(vValue, vValue >= 100 || vUnit == 1 ? 0 : 1)} ${vUnits[vUnit]}';
}
