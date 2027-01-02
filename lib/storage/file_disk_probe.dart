import 'dart:io';

import '../logic/disk_space.dart';

/// Mesure l'espace sur le téléphone : le poids du dossier de l'appli, et l'espace libre du disque
/// donné par la commande `df` du système. Si `df` manque ou répond autre chose, l'espace libre
/// reste inconnu ; rien n'est écrit dans un journal.
class FileDiskProbe implements DiskProbe {
  const FileDiskProbe(this.folder);

  final Directory folder;

  @override
  Future<DiskSpace> read() async {
    var vUsed = 0;
    try {
      await for (final vEntry in folder.list(recursive: true, followLinks: false)) {
        if (vEntry is File) {
          vUsed += await vEntry.length();
        }
      }
    } on FileSystemException {
      // Un fichier qui disparaît pendant la mesure ne la fait pas échouer
    }
    int? vFree;
    try {
      final vResult = await Process.run('df', ['-k', folder.path]);
      if (vResult.exitCode == 0) {
        vFree = parseDfFreeBytes(vResult.stdout as String);
      }
    } on Object {
      vFree = null;
    }

    return DiskSpace(usedBytes: vUsed, freeBytes: vFree);
  }
}
