import 'dart:convert';
import 'dart:io';

import '../logic/item.dart';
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
      final vJson = jsonDecode(await file.readAsString());
      final vItems = vJson is Map<String, Object?> ? vJson['items'] : null;
      if (vItems is! List) {
        return const [];
      }

      return vItems.map(JalonItem.fromJson).whereType<JalonItem>().toList();
    } on FormatException {
      // Un fichier abîmé est mis de côté plutôt qu'écrasé à la prochaine sauvegarde
      await file.copy('${file.path}.abime');

      return const [];
    }
  }

  @override
  Future<void> save(List<JalonItem> pItems) async {
    final vTemp = File('${file.path}.tmp');
    await vTemp.writeAsString(
      jsonEncode({
        'v': 1,
        'items': [for (final vItem in pItems) vItem.toJson()],
      }),
      flush: true,
    );
    await vTemp.rename(file.path);
  }
}
