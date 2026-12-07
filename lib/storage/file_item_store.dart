import 'dart:io';

import '../logic/item.dart';
import 'item_codec.dart';
import 'item_store.dart';

/// Éléments rangés dans un seul fichier JSON du dossier de l'appli, sur le téléphone.
class FileItemStore implements ItemStore {
  FileItemStore(this.file);

  final File file;

  @override
  Future<List<JalonItem>> load() async {
    if (!await file.exists()) {
      return const [];
    }
    try {
      return decodeItems(await file.readAsString());
    } on FormatException {
      // Un fichier abîmé est mis de côté plutôt qu'écrasé à la prochaine sauvegarde
      await file.copy('${file.path}.abime');

      return const [];
    }
  }

  @override
  Future<void> save(List<JalonItem> pItems) async {
    final vTemp = File('${file.path}.tmp');
    await vTemp.writeAsString(encodeItems(pItems), flush: true);
    await vTemp.rename(file.path);
  }
}
